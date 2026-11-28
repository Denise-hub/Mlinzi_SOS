'use strict';

const { toE164 } = require('./phone');
const { sosText, validCoord } = require('./message');

const MAX_ATTEMPTS = 8;
const MAX_CONTACTS = 5;
const IN_FLIGHT_MS = 2 * 60 * 1000;
const ALERT_WINDOW_MS = 48 * 60 * 60 * 1000;
const RATE_WINDOW_MS = 60 * 60 * 1000;
const RATE_MAX_NEW_ALERTS = 10;

class SosError extends Error {
  constructor(code, message) { super(message || code); this.code = code; }
}

/** Short numeric tag shared by the app, the gateway and USSD for one SOS. */
function alertTag(alertId) {
  const hex = String(alertId).replace(/[^0-9a-fA-F]/g, '').slice(0, 6);
  return hex ? String(parseInt(hex, 16)) : null;
}

function deliveryKey(uid, alertId, contactId) {
  return `${uid}__${alertId}__${contactId}`;
}

function num(value) {
  if (value === null || value === undefined || value === '') return null;
  const n = Number(value);
  return Number.isFinite(n) ? n : null;
}

/** Validates and normalises what the app (or USSD) sends. Throws SosError. */
function cleanInput(input, now) {
  if (!input || typeof input !== 'object') throw new SosError('invalid_argument', 'missing payload');
  const alertId = String(input.alertId || '');
  if (!/^[A-Za-z0-9-]{6,64}$/.test(alertId)) throw new SosError('invalid_argument', 'bad alertId');
  let createdAt = num(input.createdAt) ?? now;
  if (createdAt > now + 5 * 60 * 1000 || createdAt < now - ALERT_WINDOW_MS) createdAt = now;
  const lat = num(input.lat);
  const lon = num(input.lon);
  const hasFix = lat !== null && lon !== null && validCoord(lat, lon);
  let offset = num(input.tzOffsetMinutes);
  if (offset === null || offset < -720 || offset > 840) offset = 180;
  const contactIds = Array.isArray(input.contactIds) ? input.contactIds.map(String).slice(0, MAX_CONTACTS) : null;
  return {
    alertId,
    createdAt,
    lat: hasFix ? lat : null,
    lon: hasFix ? lon : null,
    accuracy: hasFix ? num(input.accuracy) : null,
    distress: typeof input.distress === 'string' ? input.distress.slice(0, 200) : '',
    french: input.lang !== 'en',
    offset,
    alertType: ['sos', 'journey_sos', 'overdue'].includes(input.alertType) ? input.alertType : 'sos',
    cancel: input.cancel === true,
    contactIds,
    source: ['app', 'ussd', 'retry'].includes(input.source) ? input.source : 'app',
  };
}

/**
 * Sends (or re-sends) one SOS to the user's trusted contacts through the gateway.
 * Idempotent per alert and contact: a contact already submitted or delivered is
 * never texted twice, and a send in flight is not duplicated.
 *
 * Contacts come from the user's own Firestore records, never from the request,
 * and the text is built here, so the endpoint cannot text arbitrary numbers.
 */
async function processSosAlert({ store, at, uid, input, now = Date.now() }) {
  if (!uid) throw new SosError('unauthenticated', 'sign in required');
  const a = cleanInput(input, now);
  const tag = alertTag(a.alertId);
  const existing = await store.getAlert(uid, a.alertId);

  if (a.cancel) {
    await store.saveAlert(uid, a.alertId, { cancelled: true, cancelledAt: now });
    return { alertId: a.alertId, cancelled: true, results: [] };
  }
  if (existing && existing.cancelled) {
    return { alertId: a.alertId, cancelled: true, results: [] };
  }
  if (!existing) {
    const recent = await store.countAlertsSince(uid, now - RATE_WINDOW_MS);
    if (recent >= RATE_MAX_NEW_ALERTS) throw new SosError('resource_exhausted', 'too many alerts this hour');
    await store.saveAlert(uid, a.alertId, {
      tag, createdAt: a.createdAt, receivedAt: now, source: a.source, alertType: a.alertType,
      lat: a.lat, lon: a.lon, accuracy: a.accuracy, cancelled: false,
    });
  } else if (a.lat !== null && existing.lat == null) {
    await store.saveAlert(uid, a.alertId, { lat: a.lat, lon: a.lon, accuracy: a.accuracy });
  }

  const profile = (await store.getProfile(uid)) || {};
  let contacts = (await store.getContacts(uid)) || [];
  if (a.contactIds) contacts = contacts.filter((c) => a.contactIds.includes(c.id));
  contacts = contacts.slice(0, MAX_CONTACTS);
  if (contacts.length === 0) return { alertId: a.alertId, results: [], reason: 'no_contacts_on_server' };

  const lat = a.lat ?? (existing && existing.lat);
  const lon = a.lon ?? (existing && existing.lon);
  const text = sosText({
    name: profile.fullName,
    distress: a.distress || profile.distressMessage || '',
    atMs: (existing && existing.createdAt) || a.createdAt,
    lat: lat ?? NaN, lon: lon ?? NaN,
    accuracy: a.accuracy ?? (existing && existing.accuracy),
    offsetMinutes: a.offset,
    french: a.french,
    ref: tag,
  });

  const results = [];
  const toSend = [];
  for (const c of contacts) {
    const key = deliveryKey(uid, a.alertId, c.id);
    const number = toE164(c.phone, a.offset === 120 ? '243' : '254');
    if (!number) {
      await store.writeDelivery(key, { uid, alertId: a.alertId, contactId: c.id, state: 'failed', retryable: false, reason: 'invalid_phone_number', updatedAt: now });
      results.push({ contactId: c.id, state: 'failed', retryable: false, reason: 'invalid_phone_number', attempts: 0 });
      continue;
    }
    const claim = await store.claimDelivery(key, now, (prev) => {
      if (!prev) return { ok: true };
      if (prev.state === 'submitted' || prev.state === 'delivered') return { ok: false };
      if (prev.state === 'sending' && now - (prev.claimedAt || 0) < IN_FLIGHT_MS) return { ok: false };
      if (prev.state === 'failed' && prev.retryable === false) return { ok: false };
      if ((prev.attempts || 0) >= MAX_ATTEMPTS) return { ok: false, exhausted: true };
      return { ok: true };
    }, { uid, alertId: a.alertId, contactId: c.id, phone: number });
    if (!claim.claimed) {
      const prev = claim.previous || {};
      const state = claim.exhausted ? 'failed' : prev.state;
      const reason = claim.exhausted ? 'attempts_exhausted' : (prev.reason || null);
      if (claim.exhausted) await store.writeDelivery(key, { state: 'failed', retryable: false, reason, updatedAt: now });
      results.push({ contactId: c.id, state, retryable: claim.exhausted ? false : prev.retryable !== false, reason, attempts: prev.attempts || 0, messageId: prev.messageId || null });
      continue;
    }
    toSend.push({ contact: c, key, number, attempts: claim.attempts });
  }

  if (toSend.length) {
    const sent = await at.sendSms(toSend.map((t) => t.number), text);
    for (const t of toSend) {
      const r = sent.find((x) => x.number === t.number) || { accepted: false, retryable: true, reason: 'gateway_no_recipient_result' };
      const patch = r.accepted
        ? { state: 'submitted', retryable: false, reason: null, messageId: r.messageId || null, cost: r.cost || null, submittedAt: now, updatedAt: now }
        : { state: 'failed', retryable: r.retryable, reason: r.reason, updatedAt: now };
      await store.writeDelivery(t.key, patch);
      if (r.accepted && r.messageId) await store.mapMessage(r.messageId, t.key);
      results.push({ contactId: t.contact.id, state: patch.state, retryable: patch.retryable, reason: patch.reason, attempts: t.attempts, messageId: patch.messageId || null });
    }
  }
  return { alertId: a.alertId, tag, results };
}

/** Current gateway state per contact, for the app's status screen. */
async function sosStatus({ store, uid, alertId }) {
  if (!uid) throw new SosError('unauthenticated', 'sign in required');
  if (!/^[A-Za-z0-9-]{6,64}$/.test(String(alertId || ''))) throw new SosError('invalid_argument', 'bad alertId');
  // Location updates and the all-clear are stored with a kind; this is the SOS itself.
  const rows = (await store.deliveriesForAlert(uid, alertId)).filter((d) => !d.kind || d.kind === 'sos');
  return {
    alertId,
    results: rows.map((d) => ({ contactId: d.contactId, state: d.state, retryable: d.retryable !== false, reason: d.reason || null, attempts: d.attempts || 0, messageId: d.messageId || null })),
  };
}

/** Applies a delivery report; never moves a delivered message backwards. */
async function applyDeliveryReport({ store, report, reportState, now = Date.now() }) {
  const id = report && report.id;
  const state = reportState(report && report.status);
  if (!id || !state) return { ok: false, reason: 'ignored' };
  const found = await store.deliveryByMessage(String(id));
  if (!found) return { ok: false, reason: 'unknown_message' };
  if (found.data.state === 'delivered') return { ok: true, unchanged: true };
  const patch = { state, updatedAt: now, reportStatus: String(report.status) };
  if (state === 'delivered') patch.deliveredAt = now;
  if (state === 'failed') { patch.reason = `report_${String(report.failureReason || report.status).toLowerCase()}`; patch.retryable = String(report.status) === 'AbsentSubscriber' || String(report.status) === 'Expired'; }
  await store.writeDelivery(found.key, patch);
  return { ok: true, state };
}

module.exports = { processSosAlert, sosStatus, applyDeliveryReport, alertTag, deliveryKey, cleanInput, SosError, MAX_ATTEMPTS };
