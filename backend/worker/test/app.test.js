import test from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';
import { verifyIdToken, resetKeyCache } from '../src/auth.js';
import { readUserData } from '../src/firestore.js';
import { runCall, runReport } from '../src/gateway.js';
import { newStore, signer, fakeAt, ENV, PROJECT } from './helpers.js';

const ALERT = '94d11bde-524d-4a86-b164-c5625ff42529';

function fakeFirestore(seen) {
  return async (url, init) => {
    seen.push({ url, auth: init.headers.Authorization });
    if (url.endsWith('/trustedContacts?pageSize=20')) {
      return new Response(JSON.stringify({ documents: [
        { name: `projects/${PROJECT}/databases/(default)/documents/users/user1/trustedContacts/c1`, fields: { name: { stringValue: 'MY BABY' }, phone: { stringValue: '+254700000101' } } },
      ] }));
    }
    return new Response(JSON.stringify({ fields: { fullName: { stringValue: 'Guful' }, distressMessage: { stringValue: 'Aidez-moi' } } }));
  };
}

async function setup() {
  resetKeyCache();
  const s = await signer(); const at = fakeAt(); const store = newStore(); const seen = []; const logs = [];
  const app = createApp({
    env: ENV,
    verify: (t) => verifyIdToken(t, PROJECT, { fetchImpl: s.keysFetch }),
    readUser: (uid, idToken) => readUserData({ projectId: PROJECT, uid, idToken, fetchImpl: fakeFirestore(seen) }),
    gateway: { call: (a) => runCall(store, ENV, { ...a, fetchImpl: at.fetchImpl }), report: (b) => runReport(store, b) },
    log: (o) => logs.push(o),
  });
  const call = async (name, data, token) => app.fetch(new Request(`https://gw.example/${name}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify({ data }) }));
  return { s, at, app, call, seen, logs };
}

test('callable protocol end to end: sign-in token, Firestore as the user, SMS, status', async () => {
  const { s, at, call, seen } = await setup();
  const token = await s.token();
  const res = await call('sendSosAlert', { alertId: ALERT, lat: -1.29, lon: 36.82 }, token);
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.result.results[0].state, 'submitted');
  assert.equal(seen[0].auth, `Bearer ${token}`, 'Firestore is read with the caller\'s own token');
  assert.deepEqual(at.calls[0].to, ['+254700000101']);
  assert.match(at.calls[0].message, /^SOS Guful: Aidez-moi\./);
  const st = await (await call('sosStatus', { alertId: ALERT }, token)).json();
  assert.equal(st.result.results[0].state, 'submitted');
});

test('no or bad token: UNAUTHENTICATED, nothing read or sent', async () => {
  const { at, call, seen } = await setup();
  const res = await call('sendSosAlert', { alertId: ALERT }, null);
  assert.equal(res.status, 401);
  assert.deepEqual(await res.json(), { error: { status: 'UNAUTHENTICATED', message: 'sign in required' } });
  const res2 = await call('sendSosAlert', { alertId: ALERT }, 'x.y.z');
  assert.equal(res2.status, 401);
  assert.equal(seen.length + at.calls.length, 0);
});

test('callable errors use Firebase status names the app understands', async () => {
  const { s, call } = await setup();
  const res = await call('sendAlertUpdate', { alertId: ALERT, kind: 'location', seq: 1, lat: -1.29, lon: 36.82 }, await s.token());
  assert.equal(res.status, 400);
  assert.deepEqual(await res.json(), { error: { status: 'FAILED_PRECONDITION', message: 'alert_unknown' } });
});

test('delivery reports need the secret token; a valid one marks delivered', async () => {
  const { s, app, call } = await setup();
  const token = await s.token();
  const sent = await (await call('sendSosAlert', { alertId: ALERT }, token)).json();
  const id = sent.result.results[0].messageId;
  const post = (q) => app.fetch(new Request(`https://gw.example/atDeliveryReport${q}`, {
    method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ id, status: 'Success', phoneNumber: '+254700000101', networkCode: '63902' }).toString() }));
  assert.equal((await post('?token=wrong')).status, 403);
  assert.equal((await post('')).status, 403);
  assert.equal((await post(`?token=${ENV.AT_WEBHOOK_TOKEN}`)).status, 200);
  const st = await (await call('sosStatus', { alertId: ALERT }, token)).json();
  assert.equal(st.result.results[0].state, 'delivered');
});

test('health shows configuration, never secret values', async () => {
  const { app } = await setup();
  const body = await (await app.fetch(new Request('https://gw.example/health'))).json();
  assert.deepEqual(body, { ok: true, service: 'mlinzi-sos-gateway', atEnv: 'live', atConfigured: true, webhookConfigured: true });
  assert.ok(!JSON.stringify(body).includes(ENV.AT_API_KEY));
});

test('secrets with stray whitespace still work (trimmed)', async () => {
  const { makeAt, atConfigured } = await import('../src/gateway.js');
  const env = { AT_USERNAME: ' myapp\r\n', AT_API_KEY: 'atsk_x\n', AT_ENV: 'live' };
  assert.equal(atConfigured(env), true);
  const at = makeAt(env, async () => ({ ok: true, text: async () => '{}' }));
  assert.equal(at.username, 'myapp');
  assert.equal(at.apiKey, 'atsk_x');
  assert.equal(atConfigured({ AT_USERNAME: '  ', AT_API_KEY: 'k' }), false);
});

test('Africa\'s Talking answers are audited with masked numbers and no key', async () => {
  const { auditedFetch } = await import('../src/gateway.js');
  const lines = [];
  const body = JSON.stringify({ SMSMessageData: { Message: 'Sent to 1/1 Total Cost: KES 0.8000', Recipients: [
    { number: '+254700000101', statusCode: 101, status: 'Success', messageId: 'ATXid_1', cost: 'KES 0.8000' }] } });
  const f = auditedFetch(async () => new Response(body, { status: 201 }), { AT_ENV: 'sandbox' }, (o) => lines.push(o));
  const res = await f('https://api.sandbox.africastalking.com/version1/messaging',
    { method: 'POST', headers: { apiKey: 'secret-key' }, body: 'username=sandbox&to=%2B254700000101&message=x' });
  assert.equal(await res.text(), body);
  assert.equal(lines.length, 1);
  const line = JSON.stringify(lines[0]);
  assert.ok(line.includes('+254700***101'));
  assert.ok(!line.includes('secret-key'));
  assert.equal(lines[0].recipients[0].statusCode, 101);
  assert.equal(lines[0].recipients[0].messageId, 'ATXid_1');
  assert.equal(lines[0].from, '(account default)');
});

