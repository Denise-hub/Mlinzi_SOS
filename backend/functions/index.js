'use strict';

/*
 * Mlinzi SOS backend. Africa's Talking credentials live only here, as Firebase
 * secrets / params, never in the Flutter app.
 *
 *   sendSosAlert       callable  app -> SMS to the caller's trusted contacts (Mlinzi pays)
 *   sendAlertUpdate    callable  live position update / all-clear for an SOS the server knows
 *   sosStatus          callable  per-contact gateway state for one alert
 *   createUssdLinkCode callable  6-digit code the app dials once to link its SIM for USSD
 *   atDeliveryReport   https     Africa's Talking delivery reports  (?token=AT_WEBHOOK_TOKEN)
 *   atUssd             https     Africa's Talking USSD callback     (?token=AT_WEBHOOK_TOKEN)
 */
const { onCall, onRequest, HttpsError } = require('firebase-functions/v2/https');
const { defineString, defineSecret } = require('firebase-functions/params');
const { setGlobalOptions, logger } = require('firebase-functions/v2');
const admin = require('firebase-admin');
const crypto = require('node:crypto');

const { AtClient, reportState } = require('./src/at');
const { FirestoreStore } = require('./src/store');
const { processSosAlert, sosStatus, applyDeliveryReport, SosError } = require('./src/sos');
const { handleUssd } = require('./src/ussd');
const { processAlertUpdate } = require('./src/updates');

const AT_USERNAME = defineString('AT_USERNAME', { default: 'sandbox' });
const AT_ENV = defineString('AT_ENV', { default: 'sandbox' }); // 'sandbox' | 'live'
const AT_SENDER_ID = defineString('AT_SENDER_ID', { default: '' });
const AT_API_KEY = defineSecret('AT_API_KEY');
const AT_WEBHOOK_TOKEN = defineSecret('AT_WEBHOOK_TOKEN');
const REGION = defineString('FUNCTIONS_REGION', { default: 'europe-west1' });

setGlobalOptions({ region: REGION, maxInstances: 5 });
admin.initializeApp();
const store = new FirestoreStore(admin.firestore());

function gateway(timeoutMs) {
  return new AtClient({
    username: AT_USERNAME.value(), apiKey: AT_API_KEY.value(),
    env: AT_ENV.value(), senderId: AT_SENDER_ID.value(), timeoutMs,
  });
}

function asHttpsError(error) {
  // SosError codes use underscores; callable error codes use hyphens (invalid-argument...).
  if (error instanceof SosError) return new HttpsError(String(error.code).replace(/_/g, '-'), error.message);
  logger.error('sos_error', { message: error && error.message });
  return new HttpsError('internal', 'gateway failure');
}

function tokenOk(req) {
  const expected = AT_WEBHOOK_TOKEN.value();
  const got = String(req.query.token || '');
  return expected && got.length === expected.length
    && crypto.timingSafeEqual(Buffer.from(got), Buffer.from(expected));
}

exports.sendSosAlert = onCall({ secrets: [AT_API_KEY], enforceAppCheck: false }, async (req) => {
  try {
    const out = await processSosAlert({ store, at: gateway(15000), uid: req.auth && req.auth.uid, input: req.data });
    logger.info('sos', { alert: out.alertId, results: out.results.map((r) => `${r.state}:${r.reason || ''}`) });
    return out;
  } catch (error) { throw asHttpsError(error); }
});

exports.sendAlertUpdate = onCall({ secrets: [AT_API_KEY], enforceAppCheck: false }, async (req) => {
  try {
    const out = await processAlertUpdate({ store, at: gateway(15000), uid: req.auth && req.auth.uid, input: req.data });
    logger.info('update', { alert: out.alertId, kind: out.kind, seq: out.seq, results: out.results.map((r) => `${r.state}:${r.reason || ''}`) });
    return out;
  } catch (error) { throw asHttpsError(error); }
});

exports.sosStatus = onCall(async (req) => {
  try { return await sosStatus({ store, uid: req.auth && req.auth.uid, alertId: req.data && req.data.alertId }); }
  catch (error) { throw asHttpsError(error); }
});

exports.createUssdLinkCode = onCall(async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'sign in required');
  const code = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
  await store.createLinkCode(uid, code, Date.now() + 10 * 60 * 1000);
  return { code, expiresInSeconds: 600 };
});

exports.atDeliveryReport = onRequest({ secrets: [AT_WEBHOOK_TOKEN] }, async (req, res) => {
  if (req.method !== 'POST' || !tokenOk(req)) { res.status(403).send('forbidden'); return; }
  const out = await applyDeliveryReport({ store, report: req.body || {}, reportState });
  logger.info('dlr', { id: req.body && req.body.id, status: req.body && req.body.status, out });
  res.status(200).send('ok');
});

exports.atUssd = onRequest({ secrets: [AT_API_KEY, AT_WEBHOOK_TOKEN] }, async (req, res) => {
  if (req.method !== 'POST' || !tokenOk(req)) { res.status(403).send('forbidden'); return; }
  let text;
  try {
    // USSD sessions time out quickly: keep the gateway call short.
    text = await handleUssd({ store, at: gateway(8000), phoneNumber: req.body.phoneNumber, text: req.body.text });
  } catch (error) {
    logger.error('ussd_error', { message: error && error.message });
    text = 'END Erreur Mlinzi. Appelez 112 / Mlinzi error. Call 112';
  }
  res.set('Content-Type', 'text/plain').status(200).send(text);
});
