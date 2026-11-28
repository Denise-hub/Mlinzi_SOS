import test from 'node:test';
import assert from 'node:assert/strict';
import { newStore, fakeAt, ENV } from './helpers.js';
import { runCall, runReport } from '../src/gateway.js';

const NOW = Date.UTC(2026, 10, 28, 12, 0, 0);
const UID = 'user1';
const ALERT = '94d11bde-524d-4a86-b164-c5625ff42529';
const profile = { fullName: 'Guful', distressMessage: 'Je suis en danger' };
const contacts = [{ id: 'c1', name: 'MY BABY', phone: '+254700000101' }, { id: 'c2', name: 'Nicole', phone: '+33600000102' }];
const sos = (extra = {}) => ({ alertId: ALERT, createdAt: NOW, lat: -1.2921, lon: 36.8219, accuracy: 8, lang: 'fr', tzOffsetMinutes: 180, ...extra });

test('SOS goes once per contact through the live endpoint, text built on the server', async () => {
  const store = newStore(); const at = fakeAt();
  const out = await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW, fetchImpl: at.fetchImpl });
  assert.deepEqual(out.result.results.map((r) => r.state), ['submitted', 'submitted']);
  assert.equal(at.calls.length, 1);
  assert.equal(at.calls[0].url, 'https://api.africastalking.com/version1/messaging');
  assert.equal(at.calls[0].apiKey, 'test-key');
  assert.match(at.calls[0].message, /^SOS Guful: Je suis en danger\. maps\.google\.com\/\?q=-1\.29210,36\.82190 \+\/-8m 15:00 28\/11 Ref \d+$/);
  const again = await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW + 5000, fetchImpl: at.fetchImpl });
  assert.equal(at.calls.length, 1, 'a retry never texts a contact twice');
  assert.deepEqual(again.result.results.map((r) => r.state), ['submitted', 'submitted']);
});

test('only a failed contact is retried, and a delivery report makes it delivered', async () => {
  const store = newStore();
  const first = fakeAt({ '+33600000102': 'down' });
  await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW, fetchImpl: first.fetchImpl });
  const second = fakeAt();
  await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW + 60000, fetchImpl: second.fetchImpl });
  assert.deepEqual(second.calls[0].to, ['+33600000102']);
  const st = await runCall(store, ENV, { name: 'sosStatus', uid: UID, data: { alertId: ALERT } });
  const byId = Object.fromEntries(st.result.results.map((r) => [r.contactId, r]));
  assert.equal(byId.c1.state, 'submitted'); assert.equal(byId.c2.state, 'submitted');
  await runReport(store, { id: byId.c1.messageId, status: 'Success' });
  await runReport(store, { id: byId.c2.messageId, status: 'Failed', failureReason: 'UserInBlacklist' });
  const after = Object.fromEntries((await runCall(store, ENV, { name: 'sosStatus', uid: UID, data: { alertId: ALERT } })).result.results.map((r) => [r.contactId, r]));
  assert.equal(after.c1.state, 'delivered');
  assert.equal(after.c2.state, 'failed');
  await runReport(store, { id: byId.c1.messageId, status: 'Failed' });
  const final = (await runCall(store, ENV, { name: 'sosStatus', uid: UID, data: { alertId: ALERT } })).result.results.find((r) => r.contactId === 'c1');
  assert.equal(final.state, 'delivered', 'delivered never moves backwards');
});

test('nothing is "submitted" unless Africa\'s Talking accepted it', async () => {
  const store = newStore(); const at = fakeAt({ http: 401 });
  const out = await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW, fetchImpl: at.fetchImpl });
  assert.deepEqual(out.result.results.map((r) => `${r.state}:${r.reason}`), ['failed:gateway_auth_failed', 'failed:gateway_auth_failed']);
  const low = fakeAt({ '+254700000101': 405 });
  const out2 = await runCall(newStore(), ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW, fetchImpl: low.fetchImpl });
  assert.equal(out2.result.results[0].reason, 'gateway_insufficient_balance');
  assert.equal(out2.result.results[0].retryable, true);
});

test('location updates and the all-clear need a known SOS and are never duplicated', async () => {
  const store = newStore(); const at = fakeAt();
  const loc = (seq) => ({ alertId: ALERT, kind: 'location', seq, lat: -1.29, lon: 36.82, accuracy: 10, atMs: NOW, tzOffsetMinutes: 180 });
  const early = await runCall(store, ENV, { name: 'sendAlertUpdate', uid: UID, data: loc(1), profile, contacts, now: NOW, fetchImpl: at.fetchImpl });
  assert.deepEqual(early.error, { code: 'failed_precondition', message: 'alert_unknown' });
  await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW, fetchImpl: at.fetchImpl });
  await runCall(store, ENV, { name: 'sendAlertUpdate', uid: UID, data: loc(1), profile, contacts, now: NOW + 1000, fetchImpl: at.fetchImpl });
  await runCall(store, ENV, { name: 'sendAlertUpdate', uid: UID, data: loc(1), profile, contacts, now: NOW + 2000, fetchImpl: at.fetchImpl });
  assert.equal(at.calls.length, 2);
  assert.match(at.calls[1].message, /^SOS Guful - position 1 a 15:00: /);
  const safe = await runCall(store, ENV, { name: 'sendAlertUpdate', uid: UID, data: { alertId: ALERT, kind: 'safe', atMs: NOW, lang: 'en', tzOffsetMinutes: 180 }, profile, contacts, now: NOW + 3000, fetchImpl: at.fetchImpl });
  assert.deepEqual(safe.result.results.map((r) => r.state), ['submitted', 'submitted']);
  assert.match(at.calls[2].message, /^Mlinzi SOS: Guful reported being safe at 15:00\. The alert is over\.$/);
  const st = await runCall(store, ENV, { name: 'sosStatus', uid: UID, data: { alertId: ALERT } });
  assert.equal(st.result.results.length, 2, 'follow-ups never change the SOS status');
});

test('an overdue journey alert carries the reason the app gives', async () => {
  const store = newStore(); const at = fakeAt();
  const data = sos({ alertId: 'overdue-6a1f2c3d-1111-2222-3333-444455556666', alertType: 'overdue',
    distress: "n'est pas arrive(e) a Westlands (prevu 18:40)" });
  const out = await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data, profile, contacts, now: NOW, fetchImpl: at.fetchImpl });
  assert.deepEqual(out.result.results.map((r) => r.state), ['submitted', 'submitted']);
  assert.match(at.calls[0].message, /^SOS Guful: n'est pas arrive\(e\) a Westlands \(prevu 18:40\)\. maps/);
});

test('without Africa\'s Talking credentials nothing is attempted', async () => {
  const store = newStore(); const at = fakeAt();
  const out = await runCall(store, { ...ENV, AT_API_KEY: '' }, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW, fetchImpl: at.fetchImpl });
  assert.deepEqual(out.error, { code: 'unavailable', message: 'gateway_not_configured' });
  assert.equal(at.calls.length, 0);
  const st = await runCall(store, ENV, { name: 'sosStatus', uid: UID, data: { alertId: ALERT } });
  assert.equal(st.result.results.length, 0);
});

test('a cancelled alert is never sent later', async () => {
  const store = newStore(); const at = fakeAt();
  await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: { alertId: ALERT, cancel: true }, now: NOW });
  const out = await runCall(store, ENV, { name: 'sendSosAlert', uid: UID, data: sos(), profile, contacts, now: NOW + 1000, fetchImpl: at.fetchImpl });
  assert.equal(out.result.cancelled, true);
  assert.equal(at.calls.length, 0);
});
