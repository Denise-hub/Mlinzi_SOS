'use strict';

const { processSosAlert, SosError } = require('./sos');
const { toE164 } = require('./phone');

/*
 * USSD protocol (text after the service code, digits and * only):
 *   ""                    menu for feature phones / hand dialling
 *   "1"                   SOS from the menu (no GPS)
 *   "2"                   cancel
 *   "9*TAG[*LAT*LON[*ACC]]"  SOS sent by the app in one single-step dial:
 *        TAG = numeric alert tag (alertTag), LAT = round((lat+90)*1e5),
 *        LON = round((lon+180)*1e5), ACC = metres. No "-" or "." exists in USSD.
 *   "7*CODE"              link this SIM to the Mlinzi account that created CODE
 * Replies start with CON (continue) or END and stay under 182 characters.
 */
const MAX_REPLY = 182;
const USSD_RATE_WINDOW_MS = 10 * 60 * 1000;
const USSD_RATE_MAX = 3;

function reply(kind, fr, en) {
  return `${kind} ${fr} / ${en}`.slice(0, MAX_REPLY);
}

function encodeCoord(lat, lon) {
  return { lat: Math.round((lat + 90) * 1e5), lon: Math.round((lon + 180) * 1e5) };
}

function decodeCoord(latCode, lonCode) {
  if (!/^\d{1,8}$/.test(latCode || '') || !/^\d{1,8}$/.test(lonCode || '')) return null;
  const lat = Number(latCode) / 1e5 - 90;
  const lon = Number(lonCode) / 1e5 - 180;
  if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return null;
  return { lat, lon };
}

function parse(text) {
  const parts = String(text || '').split('*').filter((p, i) => p !== '' || i > 0);
  if (parts.length === 0) return { kind: 'menu' };
  if (parts.length === 1 && parts[0] === '1') return { kind: 'sos', tag: null, coord: null };
  if (parts.length === 1 && parts[0] === '2') return { kind: 'cancel' };
  if (parts[0] === '9' && /^\d{1,9}$/.test(parts[1] || '')) {
    const coord = parts.length >= 4 ? decodeCoord(parts[2], parts[3]) : null;
    const acc = parts.length >= 5 && /^\d{1,5}$/.test(parts[4]) ? Number(parts[4]) : null;
    return { kind: 'sos', tag: parts[1], coord, accuracy: acc };
  }
  if (parts[0] === '7' && /^\d{6}$/.test(parts[1] || '')) return { kind: 'link', code: parts[1] };
  return { kind: 'unknown' };
}

async function handleUssd({ store, at, phoneNumber, text, now = Date.now() }) {
  const phone = toE164(String(phoneNumber || ''), '254');
  const cmd = parse(text);
  if (!phone) return reply('END', 'Numero inconnu', 'Unknown number');
  if (cmd.kind === 'menu') {
    return 'CON Mlinzi SOS\n1. Envoyer SOS / Send SOS\n2. Annuler / Cancel';
  }
  if (cmd.kind === 'cancel') return reply('END', 'Annule', 'Cancelled');
  if (cmd.kind === 'unknown') return reply('END', 'Code invalide', 'Invalid code');

  if (cmd.kind === 'link') {
    const uid = await store.takeLinkCode(cmd.code, now);
    if (!uid) return reply('END', 'Code expire ou invalide', 'Code expired or invalid');
    await store.linkPhone(phone, uid, now);
    return reply('END', 'SIM liee a Mlinzi', 'SIM linked to Mlinzi');
  }

  // SOS
  const uid = await store.uidForPhone(phone);
  if (!uid) {
    return reply('END', 'SIM non liee. App Mlinzi > Lier SIM. Appelez 112', 'SIM not linked. Call 112');
  }
  const recent = await store.countUssdSince(phone, now - USSD_RATE_WINDOW_MS);
  await store.recordUssd(phone, { at: now, tag: cmd.tag || null });
  if (recent >= USSD_RATE_MAX) return reply('END', 'Trop de demandes. Appelez 112', 'Too many requests. Call 112');

  // Reuse the app's alert when the tag matches one already received, so the
  // same SOS sent by USSD and internet never texts a contact twice.
  let alertId = null;
  if (cmd.tag) alertId = await store.alertIdForTag(uid, cmd.tag, now - 48 * 3600 * 1000);
  if (!alertId) alertId = `ussd-${phone.replace(/\D/g, '')}-${cmd.tag || now}`;
  try {
    const out = await processSosAlert({
      store, at, uid, now,
      input: {
        alertId, createdAt: now, source: 'ussd',
        lat: cmd.coord ? cmd.coord.lat : null, lon: cmd.coord ? cmd.coord.lon : null,
        accuracy: cmd.accuracy,
        tzOffsetMinutes: phone.startsWith('+243') ? 120 : 180,
        lang: 'fr',
      },
    });
    if (out.cancelled) return reply('END', 'Alerte annulee', 'Alert cancelled');
    const total = out.results.length;
    if (total === 0) return reply('END', 'Aucun contact. Appelez 112', 'No contacts. Call 112');
    const ok = out.results.filter((r) => r.state === 'submitted' || r.state === 'delivered').length;
    if (ok === 0) return reply('END', `SOS enregistre, SMS non envoye (${total}). Appelez 112`, 'Saved, SMS not sent. Call 112');
    return reply('END', `SOS recu. SMS soumis a ${ok}/${total} contacts`, `SOS received. SMS submitted ${ok}/${total}`);
  } catch (error) {
    if (error instanceof SosError && error.code === 'resource_exhausted') return reply('END', 'Trop d\'alertes. Appelez 112', 'Too many alerts. Call 112');
    throw error;
  }
}

module.exports = { handleUssd, parse, encodeCoord, decodeCoord, MAX_REPLY };
