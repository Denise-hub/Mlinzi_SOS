import test from 'node:test';
import assert from 'node:assert/strict';
import { verifyIdToken, resetKeyCache } from '../src/auth.js';
import { signer, PROJECT } from './helpers.js';

test('a genuine Firebase ID token gives its uid', async () => {
  resetKeyCache(); const s = await signer();
  const { uid } = await verifyIdToken(await s.token(), PROJECT, { fetchImpl: s.keysFetch });
  assert.equal(uid, 'user1');
});

test('forged, expired or foreign tokens are refused', async () => {
  resetKeyCache(); const s = await signer(); const other = await signer();
  const cases = {
    bad_signature: await other.token(),
    expired: await s.token({ exp: Math.floor(Date.now() / 1000) - 3600 }),
    wrong_audience: await s.token({ aud: 'another-project' }),
    wrong_issuer: await s.token({ iss: 'https://securetoken.google.com/another-project' }),
    bad_subject: await s.token({ sub: '' }),
    bad_algorithm: await s.token({}, { alg: 'none' }),
    malformed_token: 'abc.def',
  };
  for (const [reason, token] of Object.entries(cases)) {
    resetKeyCache();
    await assert.rejects(verifyIdToken(token, PROJECT, { fetchImpl: s.keysFetch }), (e) => e.reason === reason, reason);
  }
});
