// The SOS core, shared with the Firebase backend: ../functions/src is reused
// unchanged (SOS processing, follow-ups, Africa's Talking client, message text,
// phone formatting, delivery reports). Runs inside the Durable Object.
import sosModule from '../../functions/src/sos.js';
import updatesModule from '../../functions/src/updates.js';
import atModule from '../../functions/src/at.js';
import { withUser } from './sql_store.js';

const { processSosAlert, sosStatus, applyDeliveryReport, SosError } = sosModule;
const { processAlertUpdate } = updatesModule;
const { AtClient, reportState } = atModule;

export const CALLS = new Set(['sendSosAlert', 'sendAlertUpdate', 'sosStatus']);

// Secrets are trimmed: a pasted value can carry a space or a line break,
// which Africa's Talking rejects as invalid authentication (HTTP 401).
export const secret = (value) => String(value || '').trim();

export function atConfigured(env) { return Boolean(secret(env.AT_API_KEY) && secret(env.AT_USERNAME)); }

const mask = (n) => String(n || '').replace(/^(\+?\d{6})\d+(\d{3})$/, '$1***$2');

/** Wraps fetch so every Africa's Talking send leaves an audit line in the Worker log. */
export function auditedFetch(inner, env, log = (o) => console.log(JSON.stringify(o))) {
  return async (url, init) => {
    const started = Date.now();
    let res;
    try {
      res = await inner(url, init);
    } catch (error) {
      log({ event: 'at_send', env: env.AT_ENV, ok: false, error: String(error && error.name), ms: Date.now() - started });
      throw error;
    }
    try {
      const body = await res.clone().text();
      let recipients = null;
      let summary = null;
      try {
        const data = JSON.parse(body).SMSMessageData || {};
        summary = data.Message || null;
        recipients = (data.Recipients || []).map((r) => ({
          number: mask(r.number), statusCode: r.statusCode, status: r.status, messageId: r.messageId || null, cost: r.cost || null,
        }));
      } catch (_) { /* not JSON */ }
      const from = init && init.body ? new URLSearchParams(String(init.body)).get('from') : null;
      log({ event: 'at_send', env: env.AT_ENV, http: res.status, from: from || '(account default)', summary,
        recipients, raw: recipients ? undefined : body.slice(0, 200), ms: Date.now() - started });
    } catch (_) { /* logging must never break a send */ }
    return res;
  };
}

export function makeAt(env, fetchImpl) {
  return new AtClient({
    username: secret(env.AT_USERNAME),
    apiKey: secret(env.AT_API_KEY),
    env: env.AT_ENV === 'sandbox' ? 'sandbox' : 'live',
    senderId: env.AT_SENDER_ID || '',
    // Wrapped: Workers refuse fetch() called as a method of another object.
    // Also logs Africa's Talking's per-number answer (never the key; numbers masked).
    fetchImpl: auditedFetch(fetchImpl || ((url, init) => fetch(url, init)), env),
    timeoutMs: 15000,
  });
}

/**
 * One callable request, already authenticated. Errors are returned (not thrown)
 * as { error: { code, message } } so they survive the Durable Object RPC boundary.
 */
export async function runCall(store, env, { name, uid, data, profile, contacts, now = Date.now(), fetchImpl }) {
  try {
    if (!CALLS.has(name)) throw new SosError('not_found', 'unknown_function');
    if (name === 'sosStatus') {
      return { result: await sosStatus({ store, uid, alertId: data && data.alertId }) };
    }
    const cancelOnly = name === 'sendSosAlert' && data && data.cancel === true;
    if (!cancelOnly && !atConfigured(env)) throw new SosError('unavailable', 'gateway_not_configured');
    const s = withUser(store, uid, profile || {}, contacts || []);
    const at = cancelOnly ? null : makeAt(env, fetchImpl);
    const result = name === 'sendSosAlert'
      ? await processSosAlert({ store: s, at, uid, input: data, now })
      : await processAlertUpdate({ store: s, at, uid, input: data, now });
    return { result };
  } catch (error) {
    if (error instanceof SosError) return { error: { code: error.code, message: error.message } };
    return { error: { code: 'internal', message: 'gateway_failure' }, detail: String(error && error.message).slice(0, 200) };
  }
}

/** An Africa's Talking delivery report (already token-checked). */
export async function runReport(store, report, now = Date.now()) {
  return applyDeliveryReport({ store, report, reportState, now });
}
