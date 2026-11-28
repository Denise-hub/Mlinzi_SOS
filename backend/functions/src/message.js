'use strict';

// Mirrors lib/services/alert_text.dart so app and server texts look the same.
const GSM_BASIC = '@£$¥èéùìòÇ\nØø\rÅåΔ_ΦΓΛΩΠΨΣΘΞÆæßÉ !"#¤%&\'()*+,-./0123456789:;<=>?'
  + '¡ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÑÜ§¿abcdefghijklmnopqrstuvwxyzäöñüà';
const FOLD = {
  'á': 'a', 'â': 'a', 'ã': 'a', 'ç': 'c', 'ê': 'e', 'ë': 'e', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'û': 'u', 'ý': 'y', 'ÿ': 'y', 'œ': 'oe',
  'Á': 'A', 'À': 'A', 'Â': 'A', 'Ã': 'A', 'È': 'E', 'Ê': 'E', 'Ë': 'E', 'Í': 'I', 'Ì': 'I',
  'Î': 'I', 'Ï': 'I', 'Ó': 'O', 'Ò': 'O', 'Ô': 'O', 'Õ': 'O', 'Ú': 'U', 'Ù': 'U', 'Û': 'U',
  'Œ': 'OE', '’': "'", '‘': "'", '“': '"', '”': '"', '«': '"', '»': '"', '–': '-', '—': '-',
  '…': '...', '±': '+/-', ' ': ' ', ' ': ' ',
};

function gsm7(text) {
  let out = '';
  for (const ch of String(text)) {
    if (GSM_BASIC.includes(ch)) out += ch;
    else if (FOLD[ch] !== undefined) out += FOLD[ch];
    else out += '?';
  }
  return out;
}

function validCoord(lat, lon) {
  return Number.isFinite(lat) && Number.isFinite(lon)
    && lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180
    && !(lat === 0 && lon === 0);
}

function mapLink(lat, lon) {
  return `maps.google.com/?q=${lat.toFixed(5)},${lon.toFixed(5)}`;
}

function pad(n) { return String(n).padStart(2, '0'); }

/** "HH:mm dd/MM" in the sender's local time (offset in minutes, EAT = 180). */
function clock(atMs, offsetMinutes) {
  const d = new Date(atMs + offsetMinutes * 60000);
  return `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())} ${pad(d.getUTCDate())}/${pad(d.getUTCMonth() + 1)}`;
}

/**
 * The SOS text sent by the gateway. Built on the server from fields, never
 * taken as free text from the client, so the endpoint cannot be used to send
 * arbitrary messages at Mlinzi's cost. Fits one GSM-7 SMS when it can.
 */
function sosText({ name, distress, atMs, lat, lon, accuracy, offsetMinutes = 180, french = true, ref }) {
  const who = gsm7(String(name || (french ? 'Un utilisateur Mlinzi' : 'A Mlinzi user')).trim()).slice(0, 40);
  const why = gsm7(String(distress || '').trim()).slice(0, 80);
  const where = validCoord(lat, lon)
    ? `${mapLink(lat, lon)}${Number.isFinite(accuracy) && accuracy > 0 && accuracy <= 5000 ? ` +/-${Math.round(accuracy)}m` : ''}`
    : (french ? 'position inconnue' : 'location unknown');
  const when = clock(atMs, offsetMinutes);
  const tag = ref ? ` Ref ${ref}` : '';
  const full = gsm7(`SOS ${who}: ${why}${why && !why.endsWith('.') ? '.' : ''} ${where} ${when}${tag}`).replace(/\s+/g, ' ').trim();
  if (full.length <= 160) return full;
  return gsm7(`SOS ${who}. ${where} ${when}${tag}`);
}

function hhmm(atMs, offsetMinutes) {
  const d = new Date(atMs + offsetMinutes * 60000);
  return `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())}`;
}

function who(name, french) {
  return gsm7(String(name || (french ? 'Un utilisateur Mlinzi' : 'A Mlinzi user')).trim()).slice(0, 40);
}

/** Live position update. Mirrors locationUpdateMessage in lib/services/alert_text.dart. */
function locationText({ name, seq, atMs, lat, lon, accuracy, offsetMinutes = 180, french = true }) {
  const acc = Number.isFinite(accuracy) && accuracy > 0 && accuracy <= 5000 ? ` +/-${Math.round(accuracy)}m` : '';
  const link = `${mapLink(lat, lon)}${acc}`;
  const clockText = hhmm(atMs, offsetMinutes);
  return gsm7(french
    ? `SOS ${who(name, french)} - position ${seq} a ${clockText}: ${link}`
    : `SOS ${who(name, french)} - update ${seq} at ${clockText}: ${link}`);
}

/** All-clear. Mirrors safeMessage in lib/services/alert_text.dart. */
function safeText({ name, atMs, offsetMinutes = 180, french = true }) {
  const clockText = hhmm(atMs, offsetMinutes);
  return gsm7(french
    ? `Mlinzi SOS : ${who(name, french)} a indiqué être en sécurité à ${clockText}. L’alerte est terminée.`
    : `Mlinzi SOS: ${who(name, french)} reported being safe at ${clockText}. The alert is over.`);
}

module.exports = { gsm7, sosText, locationText, safeText, validCoord, mapLink, clock };
