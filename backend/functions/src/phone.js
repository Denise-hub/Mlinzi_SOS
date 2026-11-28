'use strict';

/** Dial codes Mlinzi serves today. Others are accepted only in full +E.164 form. */
const DIAL = { KE: '254', CD: '243' };

/**
 * Normalises a stored contact number to E.164 (+2547...). Accepts "+254...",
 * "254...", "07..." (national, using defaultDial) and spaces/dashes.
 * Returns null when it cannot be a valid mobile number.
 */
function toE164(raw, defaultDial = DIAL.KE) {
  if (typeof raw !== 'string') return null;
  const trimmed = raw.trim();
  if (!trimmed || /[A-Za-z]/.test(trimmed)) return null;
  let digits = trimmed.replace(/\D/g, '');
  if (trimmed.startsWith('+')) {
    // already international
  } else if (trimmed.startsWith('00')) {
    digits = digits.slice(2);
  } else if (digits.startsWith('0')) {
    digits = defaultDial + digits.slice(1);
  }
  if (digits.length < 9 || digits.length > 15) return null;
  return `+${digits}`;
}

module.exports = { toE164, DIAL };
