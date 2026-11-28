'use strict';

const { toE164 } = require('./phone');
const { locationText, safeText, validCoord } = require('./message');
const { SosError, MAX_ATTEMPTS } = require('./sos');

const MAX_CONTACTS = 5;
const MAX_LOCATION_SEQ = 300; // 48 h at one update every ~10 min
const IN_FLIGHT_MS = 2 * 60 * 1000;
const ALERT_WINDOW_MS = 48 * 60 * 60 * 1000;

function num(value) {
  if (value === null || value === undefined || value === '') return null;
  const n = Number(value);
  return Number.isFinite(n) ? n : null;
}

function updateKey(uid, alertId, kind, seq, contactId) {
  return `${uid}__${alertId}__${kind === 'safe' ? 'safe' : `loc${seq}`}__${contactId}`;
}

/**
 * Sends a follow-up for an SOS the server already knows: a live position update
 * (kind 'location', numbered) or the all-clear (kind 'safe', once).
 * Same guarantees as processSosAlert: contacts and text come from the server,
 * and each (alert, kind, number, contact) is texted at most once.
 */
async function processAlertUpdate({ store, at, uid, input, now = Date.now() }) {
  if (!uid) throw new SosError('unauthenticated', 'sign in required');
  if (!input || typeof input !== 'object') throw new SosError('invalid_argument', 'missing payload');
  const alertId = String(input.alertId || '');
  if (!/^[A-Za-z0-9-]{6,64}$/.test(alertId)) throw new SosError('invalid_argument', 'bad alertId');
  const kind = input.kind === 'safe' ? 'safe' : (input.kind === 'location' ? 'location' : null);
  if (!kind) throw new SosError('invalid_argument', 'bad kind');
  const seq = kind === 'location' ? num(input.seq) : 0;
  if (kind === 'location' && (!Number.isInteger(seq) || seq < 1 || seq > MAX_LOCATION_SEQ)) {
    throw new SosError('invalid_argument', 'bad seq');
  }
  const lat = num(input.lat);
  const lon = num(input.lon);
  if (kind === 'location' && !(lat !== null && lon !== null && validCoord(lat, lon))) {
    throw new SosError('invalid_argument', 'bad position');
  }
  let offset = num(input.tzOffsetMinutes);
  if (offset === null || offset < -720 || offset > 840) offset = 180;
  const french = input.lang !== 'en';

  // A follow-up only exists for an SOS that reached the server.
  const alert = await store.getAlert(uid, alertId);
  if (!alert) throw new SosError('failed_precondition', 'alert_unknown');
  if (kind === 'location') {
    if (alert.cancelled) throw new SosError('failed_precondition', 'alert_ended');
    if (now - (alert.createdAt || now) > ALERT_WINDOW_MS) throw new SosError('failed_precondition', 'alert_expired');
  }

  const profile = (await store.getProfile(uid)) || {};
  let contacts = (await store.getContacts(uid)) || [];
  const ids = Array.isArray(input.contactIds) ? input.contactIds.map(String) : null;
  if (ids) contacts = contacts.filter((c) => ids.includes(c.id));
  contacts = contacts.slice(0, MAX_CONTACTS);
  if (contacts.length === 0) return { alertId, kind, seq, results: [], reason: 'no_contacts_on_server' };

  const atMs = Math.min(num(input.atMs) ?? now, now);
  const text = kind === 'safe'
    ? safeText({ name: profile.fullName, atMs, offsetMinutes: offset, french })
    : locationText({ name: profile.fullName, seq, atMs, lat, lon, accuracy: num(input.accuracy), offsetMinutes: offset, french });

  const results = [];
  const toSend = [];
  for (const c of contacts) {
    const key = updateKey(uid, alertId, kind, seq, c.id);
    const number = toE164(c.phone, offset === 120 ? '243' : '254');
    if (!number) {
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
    }, { uid, alertId, contactId: c.id, phone: number, kind, seq });
    if (!claim.claimed) {
      const prev = claim.previous || {};
      results.push({
        contactId: c.id, state: claim.exhausted ? 'failed' : prev.state,
        retryable: claim.exhausted ? false : prev.retryable !== false,
        reason: claim.exhausted ? 'attempts_exhausted' : (prev.reason || null),
        attempts: prev.attempts || 0, messageId: prev.messageId || null,
      });
      continue;
    }
    toSend.push({ contact: c, key, number, attempts: claim.attempts });
  }

  if (toSend.length) {
    const sent = await at.sendSms(toSend.map((t) => t.number), text);
    for (const t of toSend) {
      const r = sent.find((x) => x.number === t.number) || { accepted: false, retryable: true, reason: 'gateway_no_recipient_result' };
      const patch = r.accepted
        ? { state: 'submitted', retryable: false, reason: null, messageId: r.messageId || null, submittedAt: now, updatedAt: now }
        : { state: 'failed', retryable: r.retryable, reason: r.reason, updatedAt: now };
      await store.writeDelivery(t.key, patch);
      if (r.accepted && r.messageId) await store.mapMessage(r.messageId, t.key);
      results.push({ contactId: t.contact.id, state: patch.state, retryable: patch.retryable, reason: patch.reason, attempts: t.attempts, messageId: patch.messageId || null });
    }
  }
  return { alertId, kind, seq, results };
}

module.exports = { processAlertUpdate, updateKey, MAX_LOCATION_SEQ };
