// Reads the caller's own profile and trusted contacts from the existing Firestore
// database, AS THE CALLER (their Firebase ID token). The existing security rules
// (users/{uid}/... readable only by that uid) therefore still apply: the Worker
// holds no Google service-account key and cannot read anyone else's data.

function decode(v) {
  if (!v || typeof v !== 'object') return null;
  if ('stringValue' in v) return v.stringValue;
  if ('integerValue' in v) return Number(v.integerValue);
  if ('doubleValue' in v) return Number(v.doubleValue);
  if ('booleanValue' in v) return v.booleanValue;
  if ('nullValue' in v) return null;
  if ('timestampValue' in v) return v.timestampValue;
  if ('mapValue' in v) return decodeFields((v.mapValue && v.mapValue.fields) || {});
  if ('arrayValue' in v) return ((v.arrayValue && v.arrayValue.values) || []).map(decode);
  return null;
}

export function decodeFields(fields) {
  return Object.fromEntries(Object.entries(fields || {}).map(([k, v]) => [k, decode(v)]));
}

export class FirestoreUnavailable extends Error {}

/** { profile: {fullName, distressMessage}, contacts: [{id, name, phone}] } */
export async function readUserData({ projectId, uid, idToken, fetchImpl = globalThis.fetch }) {
  const base = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/users/${encodeURIComponent(uid)}`;
  const headers = { Authorization: `Bearer ${idToken}` };
  const [p, c] = await Promise.all([
    fetchImpl(base, { headers }),
    fetchImpl(`${base}/trustedContacts?pageSize=20`, { headers }),
  ]);
  if (!(p.ok || p.status === 404) || !c.ok) {
    throw new FirestoreUnavailable(`firestore_http_${p.ok || p.status === 404 ? c.status : p.status}`);
  }
  const profile = p.status === 404 ? {} : decodeFields((await p.json()).fields);
  const docs = (await c.json()).documents || [];
  const contacts = docs.map((d) => ({ id: String(d.name).split('/').pop(), ...decodeFields(d.fields) }))
    .filter((x) => typeof x.phone === 'string' && x.phone);
  return {
    profile: { fullName: profile.fullName || '', distressMessage: profile.distressMessage || '' },
    contacts: contacts.map((x) => ({ id: x.id, name: String(x.name || ''), phone: x.phone })),
  };
}
