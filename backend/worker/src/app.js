// HTTP layer. Speaks the Firebase "callable" protocol, so the Flutter app keeps
// using cloud_functions (httpsCallableFromUrl): POST {"data": ...} with
// "Authorization: Bearer <Firebase ID token>", answer {"result": ...} or
// {"error": {"status", "message"}}.
import { AuthError } from './auth.js';
import { FirestoreUnavailable } from './firestore.js';
import { CALLS } from './gateway.js';

const STATUS = {
  invalid_argument: ['INVALID_ARGUMENT', 400],
  failed_precondition: ['FAILED_PRECONDITION', 400],
  unauthenticated: ['UNAUTHENTICATED', 401],
  permission_denied: ['PERMISSION_DENIED', 403],
  not_found: ['NOT_FOUND', 404],
  resource_exhausted: ['RESOURCE_EXHAUSTED', 429],
  unavailable: ['UNAVAILABLE', 503],
  internal: ['INTERNAL', 500],
};
const MAX_BODY = 16 * 1024;

function json(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json; charset=utf-8' } });
}

export function callableError(code, message) {
  const [status, http] = STATUS[code] || STATUS.internal;
  return json({ error: { status, message } }, http);
}

function sameSecret(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || !a || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

async function readBody(request) {
  const text = await request.text();
  if (text.length > MAX_BODY) throw new Error('too_large');
  return text;
}

/**
 * deps: { env, verify(token) -> {uid}, readUser(uid, token) -> {profile, contacts},
 *         gateway: { call(args), report(body) }, log(obj) }
 */
export function createApp({ env, verify, readUser, gateway, log = (o) => console.log(JSON.stringify(o)) }) {
  return {
    async fetch(request) {
      const url = new URL(request.url);
      const name = url.pathname.replace(/^\/+/, '');

      if (request.method === 'GET' && (name === '' || name === 'health')) {
        return json({
          ok: true,
          service: 'mlinzi-sos-gateway',
          atEnv: env.AT_ENV === 'sandbox' ? 'sandbox' : 'live',
          atConfigured: Boolean(String(env.AT_API_KEY || '').trim() && String(env.AT_USERNAME || '').trim()),
          webhookConfigured: Boolean(String(env.AT_WEBHOOK_TOKEN || '').trim()),
        });
      }

      if (name === 'atDeliveryReport') {
        if (request.method !== 'POST' || !sameSecret((url.searchParams.get('token') || '').trim(), String(env.AT_WEBHOOK_TOKEN || '').trim())) {
          return new Response('forbidden', { status: 403 });
        }
        let report;
        try {
          const text = await readBody(request);
          report = (request.headers.get('content-type') || '').includes('json')
            ? JSON.parse(text) : Object.fromEntries(new URLSearchParams(text));
        } catch { return new Response('bad request', { status: 400 }); }
        const out = await gateway.report(report);
        log({ event: 'dlr', id: report.id, status: report.status, failureReason: report.failureReason, out });
        return new Response('ok', { status: 200 });
      }

      if (!CALLS.has(name)) return new Response('not found', { status: 404 });
      if (request.method !== 'POST') return callableError('invalid_argument', 'POST required');

      let data;
      try {
        const body = JSON.parse(await readBody(request));
        if (!body || typeof body !== 'object' || !('data' in body)) throw new Error('no data');
        data = body.data;
      } catch { return callableError('invalid_argument', 'bad request body'); }

      const token = (request.headers.get('authorization') || '').replace(/^Bearer\s+/i, '');
      let uid;
      try { ({ uid } = await verify(token)); } catch (error) {
        log({ event: 'auth_refused', reason: error instanceof AuthError ? error.reason : 'error' });
        return callableError('unauthenticated', 'sign in required');
      }

      // Profile and contacts only for sends (not for status or cancel).
      let profile = {}; let contacts = [];
      const needsUser = name !== 'sosStatus' && !(data && data.cancel === true);
      if (needsUser) {
        try { ({ profile, contacts } = await readUser(uid, token)); } catch (error) {
          log({ event: 'firestore_error', reason: error instanceof FirestoreUnavailable ? error.message : 'error' });
          return callableError('unavailable', 'contacts_unavailable');
        }
      }

      const out = await gateway.call({ name, uid, data, profile, contacts });
      if (out.error) {
        log({ event: 'call_error', name, code: out.error.code, message: out.error.message, detail: out.detail });
        return callableError(out.error.code, out.error.message);
      }
      const r = out.result || {};
      log({ event: name, alert: r.alertId, kind: r.kind, seq: r.seq,
        results: (r.results || []).map((x) => `${x.state}:${x.reason || ''}`), reason: r.reason });
      return json({ result: r });
    },
  };
}
