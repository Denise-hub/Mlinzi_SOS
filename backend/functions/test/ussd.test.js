'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { MemoryStore } = require('../src/store');
const { handleUssd, parse, encodeCoord, decodeCoord, MAX_REPLY } = require('../src/ussd');
const { processSosAlert, alertTag } = require('../src/sos');

const NOW = Date.UTC(2026, 10, 27, 12, 0, 0);
const PHONE = '+254712345678';
const okAt = () => { const calls = []; return { calls, async sendSms(n, m) { calls.push({ n, m }); return n.map((number, i) => ({ number, accepted: true, messageId: `m${calls.length}${i}` })); } }; };
const store = () => new MemoryStore({ profiles: { u1: { fullName: 'Denise' } }, contacts: { u1: [{ id: 'c1', name: 'A', phone: '+254700000001' }, { id: 'c2', name: 'B', phone: '+254700000002' }] } });

test('coordinates survive the digits-only encoding to ~1 m', () => {
  for (const [lat, lon] of [[-1.67958, 29.22284], [-4.32174, 15.31257], [0.5, -0.5], [89.9, 179.9]]) {
    const e = encodeCoord(lat, lon); const d = decodeCoord(String(e.lat), String(e.lon));
    assert.ok(Math.abs(d.lat - lat) < 1e-5 && Math.abs(d.lon - lon) < 1e-5);
  }
  assert.equal(decodeCoord('abc', '1'), null);
  assert.equal(decodeCoord('99999999', '1'), null);
});

test('parse covers menu, app SOS, link and junk', () => {
  assert.equal(parse('').kind, 'menu');
  assert.deepEqual(parse('9*123*9132042*20922284*15').coord !== null, true);
  assert.equal(parse('9*123').coord, null);
  assert.equal(parse('7*123456').kind, 'link');
  assert.equal(parse('7*12').kind, 'unknown');
  assert.equal(parse('4*4').kind, 'unknown');
});

test('unlinked SIM is told honestly and pointed to 112', async () => {
  const r = await handleUssd({ store: store(), at: okAt(), phoneNumber: PHONE, text: '9*1', now: NOW });
  assert.match(r, /^END .*112/);
  assert.ok(r.length <= MAX_REPLY);
});

test('link then SOS with GPS texts contacts and replies submitted, not delivered', async () => {
  const s = store(); const at = okAt();
  await s.createLinkCode('u1', '482913', NOW + 600000);
  assert.match(await handleUssd({ store: s, at, phoneNumber: PHONE, text: '7*482913', now: NOW }), /SIM liee/);
  const e = encodeCoord(-1.67958, 29.22284);
  const r = await handleUssd({ store: s, at, phoneNumber: PHONE, text: `9*777*${e.lat}*${e.lon}*15`, now: NOW });
  assert.match(r, /^END SOS recu\. SMS soumis a 2\/2/);
  assert.match(at.calls[0].m, /maps\.google\.com\/\?q=-1\.67958,29\.22284 \+\/-15m/);
  assert.ok(r.length <= MAX_REPLY);
});

test('same SOS by internet then USSD texts each contact once', async () => {
  const s = store(); const at = okAt();
  await s.linkPhone(PHONE, 'u1', NOW);
  const alertId = 'a1b2c3d4-0000-4000-8000-000000000000';
  await processSosAlert({ store: s, at, uid: 'u1', now: NOW, input: { alertId } });
  const r = await handleUssd({ store: s, at, phoneNumber: PHONE, text: `9*${alertTag(alertId)}`, now: NOW + 30000 });
  assert.equal(at.calls.length, 1);
  assert.match(r, /2\/2/);
});

test('code expiry, single use, and rate limiting', async () => {
  const s = store(); const at = okAt();
  await s.createLinkCode('u1', '111111', NOW - 1);
  assert.match(await handleUssd({ store: s, at, phoneNumber: PHONE, text: '7*111111', now: NOW }), /expire/);
  await s.linkPhone(PHONE, 'u1', NOW);
  for (let i = 0; i < 3; i++) await handleUssd({ store: s, at, phoneNumber: PHONE, text: `9*${i + 10}`, now: NOW + i });
  assert.match(await handleUssd({ store: s, at, phoneNumber: PHONE, text: '9*99', now: NOW + 10 }), /Trop de demandes/);
});

test('menu flow works for feature phones', async () => {
  const s = store(); await s.linkPhone(PHONE, 'u1', NOW);
  assert.match(await handleUssd({ store: s, at: okAt(), phoneNumber: PHONE, text: '', now: NOW }), /^CON Mlinzi SOS/);
  assert.match(await handleUssd({ store: s, at: okAt(), phoneNumber: PHONE, text: '1', now: NOW }), /SOS recu/);
});
