// Cloudflare Worker entry: wires the HTTP layer to one Durable Object (SQLite)
// that holds all gateway state. One object keeps duplicate prevention strictly
// serial; Mlinzi's volume is far below what one object handles.
import { DurableObject } from 'cloudflare:workers';
import { createApp } from './app.js';
import { verifyIdToken } from './auth.js';
import { readUserData } from './firestore.js';
import { SqlStore } from './sql_store.js';
import { runCall, runReport } from './gateway.js';

export class Gateway extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.store = new SqlStore(ctx.storage.sql);
  }

  async call(args) { return runCall(this.store, this.env, args); }

  async report(body) { return runReport(this.store, body); }
}

export default {
  async fetch(request, env) {
    const stub = env.GATEWAY.get(env.GATEWAY.idFromName('main'));
    const app = createApp({
      env,
      verify: (token) => verifyIdToken(token, env.FIREBASE_PROJECT_ID),
      readUser: (uid, token) => readUserData({ projectId: env.FIREBASE_PROJECT_ID, uid, idToken: token }),
      gateway: { call: (a) => stub.call(a), report: (b) => stub.report(b) },
    });
    return app.fetch(request);
  },
};
