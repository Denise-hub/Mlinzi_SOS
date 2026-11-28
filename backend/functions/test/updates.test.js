'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { MemoryStore } = require('../src/store');
const { processSosAlert, sosStatus } = require('../src/sos');
const { processAlertUpdate } = require('../src/updates');

const NOW = Date.UTC(2026, 10, 28, 11, 0, 0);
const UID = 'user1';
const ALERT = '94d11bde-524d-4a86-b164-c5625ff42529';

function fakeAt(plan = {}) {
  const calls = [];
  return {
    calls,
    async sendSms(numbers, message) {
      calls.push({ numbers, message });
      return numbers.map((number) => (plan[number] === 'down'
        ? { number, accepted: false, retryable: true, reason: 'gateway_unreachable' }
        : { number, accepted: true, retryable: false, reason: null, messageId: `m_${number}_${calls.length}` }));
    },
  };
}

function store() {
  const s = new MemoryStore();
  s.profiles[UID] = { fullName: 'Guful', distressMessage: 'Je suis en danger' };
  s.contacts[UID] = [{ id: 'c1', phone: '+254700000101' }, { id: 'c2', phone: '+33600000102' }];
  return s;
}

const loc = (seq, extra = {}) => ({ alertId: ALERT, kind: 'location', seq, lat: -1.2921, lon: 36.8219, accuracy: 12, atMs: NOW, tzOffsetMinutes: 180, ...extra });

test('a follow-up needs an SOS the server knows', async () => {
  const s = store(); const at = fakeAt();
  await assert.rejects(processAlertUpdate({ store: s, at, uid: UID, input: loc(1), now: NOW }), (e) => e.code === 'failed_precondition' && e.message === 'alert_unknown');
  assert.equal(at.calls.length, 0);
});

test('a location update goes once per number and contact, text built on the server', async () => {
  const s = store(); const at = fakeAt();
  await processSosAlert({ store: s, at, uid: UID, input: { alertId: ALERT, createdAt: NOW, lat: -1.29, lon: 36.82 }, now: NOW });
  const first = await processAlertUpdate({ store: s, at, uid: UID, input: loc(1), now: NOW + 60000 });
  assert.deepEqual(first.results.map((r) => r.state), ['submitted', 'submitted']);
  assert.match(at.calls[1].message, /^SOS Guful - position 1 a 14:00: maps\.google\.com\/\?q=-1\.29210,36\.82190 \+\/-12m$/);
  const again = await processAlertUpdate({ store: s, at, uid: UID, input: loc(1), now: NOW + 70000 });
  assert.equal(at.calls.length, 2, 'the same update is never texted twice');
  assert.deepEqual(again.results.map((r) => r.state), ['submitted', 'submitted']);
  await processAlertUpdate({ store: s, at, uid: UID, input: loc(2), now: NOW + 120000 });
  assert.equal(at.calls.length, 3, 'a new number is a new message');
});

test('follow-ups do not change the SOS status', async () => {
  const s = store(); const at = fakeAt({ '+33600000102': 'down' });
  await processSosAlert({ store: s, at, uid: UID, input: { alertId: ALERT, createdAt: NOW }, now: NOW });
  await processAlertUpdate({ store: s, at: fakeAt(), uid: UID, input: loc(1), now: NOW + 1000 });
  const st = await sosStatus({ store: s, uid: UID, alertId: ALERT });
  assert.equal(st.results.length, 2);
  assert.deepEqual(st.results.map((r) => r.state).sort(), ['failed', 'submitted']);
});

test('the all-clear goes once, even after the alert is ended; location stops', async () => {
  const s = store(); const at = fakeAt();
  await processSosAlert({ store: s, at, uid: UID, input: { alertId: ALERT, createdAt: NOW }, now: NOW });
  await processSosAlert({ store: s, at, uid: UID, input: { alertId: ALERT, cancel: true }, now: NOW + 1000 });
  const safe = await processAlertUpdate({ store: s, at, uid: UID, input: { alertId: ALERT, kind: 'safe', atMs: NOW + 1000, lang: 'en' }, now: NOW + 2000 });
  assert.deepEqual(safe.results.map((r) => r.state), ['submitted', 'submitted']);
  assert.match(at.calls[at.calls.length - 1].message, /^Mlinzi SOS: Guful reported being safe at 14:00\. The alert is over\.$/);
  const n = at.calls.length;
  await processAlertUpdate({ store: s, at, uid: UID, input: { alertId: ALERT, kind: 'safe' }, now: NOW + 3000 });
  assert.equal(at.calls.length, n);
  await assert.rejects(processAlertUpdate({ store: s, at, uid: UID, input: loc(3), now: NOW + 4000 }), (e) => e.message === 'alert_ended');
});

test('bad input and anonymous callers are refused', async () => {
  const s = store(); const at = fakeAt();
  await assert.rejects(processAlertUpdate({ store: s, at, uid: null, input: loc(1), now: NOW }), (e) => e.code === 'unauthenticated');
  await assert.rejects(processAlertUpdate({ store: s, at, uid: UID, input: loc(0), now: NOW }), (e) => e.code === 'invalid_argument');
  await assert.rejects(processAlertUpdate({ store: s, at, uid: UID, input: { alertId: ALERT, kind: 'free_text' }, now: NOW }), (e) => e.code === 'invalid_argument');
  await assert.rejects(processAlertUpdate({ store: s, at, uid: UID, input: loc(1, { lat: 0, lon: 0 }), now: NOW }), (e) => e.code === 'invalid_argument');
});
