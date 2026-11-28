import { DatabaseSync } from 'node:sqlite';
import { SqlStore } from '../src/sql_store.js';

/** Mimics Durable Object ctx.storage.sql over node:sqlite. */
export function memorySql() {
  const db = new DatabaseSync(':memory:');
  return {
    exec(query, ...bindings) {
      const st = db.prepare(query);
      const rows = /^\s*(SELECT|WITH)/i.test(query) ? st.all(...bindings) : (st.run(...bindings), []);
      return { toArray: () => rows, one: () => rows[0] };
    },
  };
}

export const newStore = () => new SqlStore(memorySql());

export const PROJECT = 'mlinzi-sos-goma';
const enc = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');

export async function signer() {
  const pair = await crypto.subtle.generateKey(
    { name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' },
    true, ['sign', 'verify']);
  const jwk = { ...(await crypto.subtle.exportKey('jwk', pair.publicKey)), kid: 'k1', alg: 'RS256', use: 'sig' };
  async function token(claims = {}, header = {}) {
    const now = Math.floor(Date.now() / 1000);
    const h = enc({ alg: 'RS256', kid: 'k1', typ: 'JWT', ...header });
    const p = enc({ aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`, sub: 'user1', user_id: 'user1',
      iat: now - 10, exp: now + 3600, auth_time: now - 100, ...claims });
    const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', pair.privateKey, new TextEncoder().encode(`${h}.${p}`));
    return `${h}.${p}.${Buffer.from(sig).toString('base64url')}`;
  }
  const keysFetch = async () => new Response(JSON.stringify({ keys: [jwk] }), { headers: { 'cache-control': 'public, max-age=3600' } });
  return { token, keysFetch };
}

/** Fake Africa's Talking: records calls, answers per number ('ok' | 'down' | status code). */
let seq = 0;
export function fakeAt(plan = {}) {
  const calls = [];
  const fetchImpl = async (url, init) => {
    const body = new URLSearchParams(init.body);
    calls.push({ url, apiKey: init.headers.apiKey, to: body.get('to').split(','), message: body.get('message'), username: body.get('username') });
    if (plan.http) return new Response('err', { status: plan.http });
    const Recipients = body.get('to').split(',').map((number, i) => {
      const p = plan[number] || 'ok';
      if (p === 'ok') return { number, statusCode: 101, status: 'Success', messageId: `ATXid_${++seq}_${i}`, cost: 'KES 0.8000' };
      if (p === 'down') return { number, statusCode: 500, status: 'InternalServerError' };
      return { number, statusCode: p, status: 'Failed' };
    });
    return new Response(JSON.stringify({ SMSMessageData: { Message: 'Sent', Recipients } }), { status: 201 });
  };
  return { calls, fetchImpl };
}

export const ENV = { AT_USERNAME: 'mlinzi', AT_API_KEY: 'test-key', AT_ENV: 'live', AT_SENDER_ID: '', AT_WEBHOOK_TOKEN: 'w'.repeat(32), FIREBASE_PROJECT_ID: PROJECT };
