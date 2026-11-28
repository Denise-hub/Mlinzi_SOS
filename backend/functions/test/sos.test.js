'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { MemoryStore } = require('../src/store');
const { processSosAlert, sosStatus, applyDeliveryReport, alertTag, SosError } = require('../src/sos');
const { AtClient, reportState } = require('../src/at');
const { sosText, gsm7 } = require('../src/message');
const { toE164 } = require('../src/phone');

const NOW = Date.UTC(2026, 10, 27, 12, 0, 0);
const UID = 'user1';
const ALERT = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

function fakeAt(plan = {}) {
  const calls = [];
  return {
    calls,
    async sendSms(numbers, message) {
      calls.push({ numbers, message });
      return numbers.map((number) => {
        const p = plan[number] || 'ok';
        if (p === 'ok') return { number, accepted: true, retryable: false, reason: null, messageId: `ATPid_${number}_${calls.length}`, cost: 'KES 0.8' };
        if (p === 'down') return { number, accepted: false, retryable: true, reason: 'gateway_unreachable' };
        return { number, accepted: false, retryable: false, reason: p };
      });
    },
  };
}

function storeWith(contacts) {
  return new MemoryStore({
    profiles: { [UID]: { fullName: 'Denise M', distressMessage: "J'ai besoin d'aide" } },
    contacts: { [UID]: contacts },
  });
}

const TWO = [
  { id: 'c1', name: 'Amani', phone: '+254712000001' },
  { id: 'c2', name: 'Baraka', phone: '0712000002' },
];

test('sends one SMS per trusted contact and reports submitted', async () => {
  const store = storeWith(TWO); const at = fakeAt();
  const out = await processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: ALERT, lat: -1.28333, lon: 36.81667, accuracy: 12 } });
  assert.equal(out.results.length, 2);
  assert.ok(out.results.every((r) => r.state === 'submitted'));
  assert.deepEqual(at.calls[0].numbers, ['+254712000001', '+254712000002']);
  assert.match(at.calls[0].message, /^SOS Denise M: J'ai besoin d'aide\. maps\.google\.com\/\?q=-1\.28333,36\.81667 \+\/-12m 15:00 27\/11 Ref \d+$/);
  assert.ok(at.calls[0].message.length <= 160);
});

test('a repeated call never texts a contact twice (duplicate prevention)', async () => {
  const store = storeWith(TWO); const at = fakeAt();
  await processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: ALERT } });
  const again = await processSosAlert({ store, at, uid: UID, now: NOW + 1000, input: { alertId: ALERT } });
  assert.equal(at.calls.length, 1);
  assert.ok(again.results.every((r) => r.state === 'submitted'));
});

test('retryable gateway failure is retried later, permanent failure is not', async () => {
  const store = storeWith(TWO);
  const first = fakeAt({ '+254712000001': 'down', '+254712000002': 'invalid_phone_number' });
  const out = await processSosAlert({ store, at: first, uid: UID, now: NOW, input: { alertId: ALERT } });
  const byId = Object.fromEntries(out.results.map((r) => [r.contactId, r]));
  assert.equal(byId.c1.state, 'failed'); assert.equal(byId.c1.retryable, true);
  assert.equal(byId.c2.state, 'failed'); assert.equal(byId.c2.retryable, false);
  const second = fakeAt();
  const out2 = await processSosAlert({ store, at: second, uid: UID, now: NOW + 60000, input: { alertId: ALERT } });
  assert.deepEqual(second.calls[0].numbers, ['+254712000001']);
  assert.equal(out2.results.find((r) => r.contactId === 'c1').state, 'submitted');
  assert.equal(out2.results.find((r) => r.contactId === 'c2').state, 'failed');
});

test('a send still in flight is not duplicated by a parallel retry', async () => {
  const store = storeWith([TWO[0]]);
  await store.claimDelivery(`${UID}__${ALERT}__c1`, NOW, () => ({ ok: true }), { uid: UID, alertId: ALERT, contactId: 'c1' });
  const at = fakeAt();
  const out = await processSosAlert({ store, at, uid: UID, now: NOW + 5000, input: { alertId: ALERT } });
  assert.equal(at.calls.length, 0);
  assert.equal(out.results[0].state, 'sending');
});

test('attempts are capped', async () => {
  const store = storeWith([TWO[0]]); const at = fakeAt({ '+254712000001': 'down' });
  let t = NOW;
  for (let i = 0; i < 10; i++) { t += 60000; await processSosAlert({ store, at, uid: UID, now: t, input: { alertId: ALERT } }); }
  assert.equal(at.calls.length, 8);
  const status = await sosStatus({ store, uid: UID, alertId: ALERT });
  assert.equal(status.results[0].reason, 'attempts_exhausted');
});

test('cancelled alerts send nothing', async () => {
  const store = storeWith(TWO); const at = fakeAt();
  await processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: ALERT, cancel: true } });
  const out = await processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: ALERT } });
  assert.equal(out.cancelled, true); assert.equal(at.calls.length, 0);
});

test('requires sign-in, valid ids, and limits new alerts per hour', async () => {
  const store = storeWith(TWO); const at = fakeAt();
  await assert.rejects(processSosAlert({ store, at, uid: null, input: { alertId: ALERT } }), (e) => e instanceof SosError && e.code === 'unauthenticated');
  await assert.rejects(processSosAlert({ store, at, uid: UID, input: { alertId: 'x"; drop' } }), (e) => e.code === 'invalid_argument');
  for (let i = 0; i < 10; i++) await processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: `alert-000${i}` } });
  await assert.rejects(processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: 'alert-0010' } }), (e) => e.code === 'resource_exhausted');
});

test('contacts come from the server, not the request', async () => {
  const store = storeWith([TWO[0]]); const at = fakeAt();
  await processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: ALERT, contacts: [{ phone: '+254799999999' }], message: 'free text' } });
  assert.deepEqual(at.calls[0].numbers, ['+254712000001']);
  assert.ok(!at.calls[0].message.includes('free text'));
});

test('no contacts on the server is reported, not hidden', async () => {
  const out = await processSosAlert({ store: storeWith([]), at: fakeAt(), uid: UID, now: NOW, input: { alertId: ALERT } });
  assert.equal(out.reason, 'no_contacts_on_server');
});

test('delivery reports move submitted -> delivered and never backwards', async () => {
  const store = storeWith([TWO[0]]); const at = fakeAt();
  const out = await processSosAlert({ store, at, uid: UID, now: NOW, input: { alertId: ALERT } });
  const id = out.results[0].messageId;
  await applyDeliveryReport({ store, report: { id, status: 'Success' }, reportState });
  await applyDeliveryReport({ store, report: { id, status: 'Failed' }, reportState });
  const s = await sosStatus({ store, uid: UID, alertId: ALERT });
  assert.equal(s.results[0].state, 'delivered');
  assert.equal((await applyDeliveryReport({ store, report: { id: 'nope', status: 'Success' }, reportState })).reason, 'unknown_message');
});

test('message falls back to the short form when too long and stays GSM-7', () => {
  const long = sosText({ name: 'Ntirihera', distress: 'x'.repeat(200), atMs: NOW, lat: -1.68, lon: 29.22, offsetMinutes: 120, french: true, ref: '42' });
  assert.ok(long.length <= 160);
  assert.match(long, /14:00 27\/11 Ref 42/);
  assert.equal(gsm7('Désolé – “ok” ±'), 'Désolé - "ok" +/-');
  assert.match(sosText({ name: 'A', atMs: NOW, lat: NaN, lon: NaN, french: false }), /location unknown/);
});

test('phone normalisation', () => {
  assert.equal(toE164('0712 345 678'), '+254712345678');
  assert.equal(toE164('0812345678', '243'), '+243812345678');
  assert.equal(toE164('+243 81 234 5678'), '+243812345678');
  assert.equal(toE164('abc'), null);
  assert.equal(toE164('123'), null);
});

test('alert tag is stable and numeric', () => {
  assert.equal(alertTag(ALERT), String(parseInt('3f2a9c', 16)));
});

test('AT client parses accepted, rejected and transport failures', async () => {
  const body = { SMSMessageData: { Recipients: [
    { number: '+254712000001', statusCode: 101, status: 'Success', messageId: 'ATPid_1', cost: 'KES 0.8' },
    { number: '+254712000002', statusCode: 403, status: 'InvalidPhoneNumber' },
    { number: '+254712000003', statusCode: 405, status: 'InsufficientBalance' },
  ] } };
  let seen;
  const at = new AtClient({ username: 'sandbox', apiKey: 'k', fetchImpl: async (url, init) => { seen = { url, init }; return { ok: true, status: 201, text: async () => JSON.stringify(body) }; } });
  const r = await at.sendSms(['+254712000001', '+254712000002', '+254712000003', '+254712000004'], 'hi');
  assert.equal(seen.url, 'https://api.sandbox.africastalking.com/version1/messaging');
  assert.equal(seen.init.headers.apiKey, 'k');
  assert.match(seen.init.body, /username=sandbox&to=%2B254712000001%2C/);
  assert.deepEqual(r.map((x) => [x.accepted, x.retryable, x.reason]), [
    [true, false, null], [false, false, 'invalid_phone_number'], [false, true, 'gateway_insufficient_balance'], [false, true, 'gateway_no_recipient_result'],
  ]);
  const down = new AtClient({ username: 'u', apiKey: 'k', fetchImpl: async () => { throw new TypeError('fetch failed'); } });
  assert.deepEqual((await down.sendSms(['+254712000001'], 'x'))[0], { number: '+254712000001', accepted: false, retryable: true, reason: 'gateway_unreachable' });
  const auth = new AtClient({ username: 'u', apiKey: 'bad', fetchImpl: async () => ({ ok: false, status: 401, text: async () => 'The supplied authentication is invalid' }) });
  assert.equal((await auth.sendSms(['+254712000001'], 'x'))[0].reason, 'gateway_auth_failed');
});
