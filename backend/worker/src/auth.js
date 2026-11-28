// Firebase ID-token verification with Web Crypto only (works in Workers and Node 22).
// Follows https://firebase.google.com/docs/auth/admin/verify-id-tokens
// (RS256, key from Google's securetoken JWKS, aud = project id,
//  iss = https://securetoken.google.com/<project id>, not expired, sub = uid).

export const JWKS_URL = 'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';
const SKEW_S = 60;

let cache = { keys: null, until: 0 };

export function resetKeyCache() { cache = { keys: null, until: 0 }; }

function b64urlBytes(part) {
  const b64 = part.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((part.length + 3) % 4);
  const bin = atob(b64);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

function b64urlJson(part) {
  return JSON.parse(new TextDecoder().decode(b64urlBytes(part)));
}

async function publicKeys(fetchImpl, nowMs) {
  if (cache.keys && nowMs < cache.until) return cache.keys;
  const res = await fetchImpl(JWKS_URL);
  if (!res.ok) throw new AuthError('keys_unavailable');
  const json = await res.json();
  const maxAge = Number((/max-age=(\d+)/.exec(res.headers.get('cache-control') || '') || [])[1] || 3600);
  cache = { keys: Object.fromEntries((json.keys || []).map((k) => [k.kid, k])), until: nowMs + Math.min(maxAge, 6 * 3600) * 1000 };
  return cache.keys;
}

export class AuthError extends Error {
  constructor(reason) { super(reason); this.reason = reason; }
}

/** Returns { uid, claims } or throws AuthError. */
export async function verifyIdToken(token, projectId, { fetchImpl = globalThis.fetch, nowMs = Date.now() } = {}) {
  if (!token || typeof token !== 'string') throw new AuthError('missing_token');
  const parts = token.split('.');
  if (parts.length !== 3) throw new AuthError('malformed_token');
  let header; let payload;
  try { header = b64urlJson(parts[0]); payload = b64urlJson(parts[1]); } catch { throw new AuthError('malformed_token'); }
  if (header.alg !== 'RS256' || !header.kid) throw new AuthError('bad_algorithm');

  const now = Math.floor(nowMs / 1000);
  if (payload.aud !== projectId) throw new AuthError('wrong_audience');
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) throw new AuthError('wrong_issuer');
  if (typeof payload.sub !== 'string' || !payload.sub || payload.sub.length > 128) throw new AuthError('bad_subject');
  if (!(payload.exp > now - SKEW_S)) throw new AuthError('expired');
  if (!(payload.iat <= now + SKEW_S)) throw new AuthError('issued_in_future');
  if (payload.auth_time !== undefined && !(payload.auth_time <= now + SKEW_S)) throw new AuthError('auth_time_in_future');

  let keys = await publicKeys(fetchImpl, nowMs);
  if (!keys[header.kid]) { resetKeyCache(); keys = await publicKeys(fetchImpl, nowMs); } // keys rotate
  const jwk = keys[header.kid];
  if (!jwk) throw new AuthError('unknown_key');
  const key = await crypto.subtle.importKey('jwk', { kty: jwk.kty, n: jwk.n, e: jwk.e, alg: 'RS256', ext: true },
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
  const ok = await crypto.subtle.verify('RSASSA-PKCS1-v1_5', key, b64urlBytes(parts[2]),
    new TextEncoder().encode(`${parts[0]}.${parts[1]}`));
  if (!ok) throw new AuthError('bad_signature');
  return { uid: payload.sub, claims: payload };
}
