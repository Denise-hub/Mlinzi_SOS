// Gateway state in Durable Object SQLite. Same methods and semantics as
// FirestoreStore / MemoryStore in ../functions/src/store.js, so the existing
// SOS logic runs unchanged. Every method runs synchronously against SQLite
// (no await inside), so claimDelivery's read-decide-write is atomic in the
// single-threaded Durable Object: one contact is never texted twice.

const SCHEMA = [
  `CREATE TABLE IF NOT EXISTS alerts (key TEXT PRIMARY KEY, uid TEXT NOT NULL, alert_id TEXT NOT NULL,
     tag TEXT, received_at INTEGER, data TEXT NOT NULL)`,
  'CREATE INDEX IF NOT EXISTS alerts_uid ON alerts (uid, received_at)',
  `CREATE TABLE IF NOT EXISTS deliveries (key TEXT PRIMARY KEY, uid TEXT, alert_id TEXT, data TEXT NOT NULL)`,
  'CREATE INDEX IF NOT EXISTS deliveries_alert ON deliveries (uid, alert_id)',
  'CREATE TABLE IF NOT EXISTS messages (message_id TEXT PRIMARY KEY, key TEXT NOT NULL)',
];

export class SqlStore {
  /** @param sql  ctx.storage.sql (exec(query, ...bindings) -> cursor with toArray()) */
  constructor(sql) {
    this.sql = sql;
    for (const s of SCHEMA) sql.exec(s);
  }

  rows(q, ...b) { return this.sql.exec(q, ...b).toArray(); }

  // Profiles and contacts come from Firestore (per request), see withUser().
  async getProfile() { return null; }
  async getContacts() { return []; }

  async getAlert(uid, alertId) {
    const r = this.rows('SELECT data FROM alerts WHERE key = ?', `${uid}__${alertId}`)[0];
    return r ? JSON.parse(r.data) : null;
  }

  async saveAlert(uid, alertId, data) {
    const key = `${uid}__${alertId}`;
    const r = this.rows('SELECT data FROM alerts WHERE key = ?', key)[0];
    const merged = { ...(r ? JSON.parse(r.data) : {}), uid, alertId, ...data };
    this.sql.exec(`INSERT INTO alerts (key, uid, alert_id, tag, received_at, data) VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET tag = excluded.tag, received_at = excluded.received_at, data = excluded.data`,
    key, uid, alertId, merged.tag ?? null, merged.receivedAt ?? null, JSON.stringify(merged));
  }

  async countAlertsSince(uid, since) {
    return this.rows('SELECT COUNT(*) AS n FROM alerts WHERE uid = ? AND received_at >= ?', uid, since)[0].n;
  }

  async alertIdForTag(uid, tag, since) {
    const r = this.rows('SELECT alert_id FROM alerts WHERE uid = ? AND tag = ? AND received_at >= ? LIMIT 1', uid, tag, since)[0];
    return r ? r.alert_id : null;
  }

  readDelivery(key) {
    const r = this.rows('SELECT data FROM deliveries WHERE key = ?', key)[0];
    return r ? JSON.parse(r.data) : null;
  }

  putDelivery(key, data) {
    this.sql.exec(`INSERT INTO deliveries (key, uid, alert_id, data) VALUES (?, ?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET uid = excluded.uid, alert_id = excluded.alert_id, data = excluded.data`,
    key, data.uid ?? null, data.alertId ?? null, JSON.stringify(data));
  }

  async writeDelivery(key, patch) { this.putDelivery(key, { ...(this.readDelivery(key) || {}), ...patch }); }

  async claimDelivery(key, now, decide, base) {
    const prev = this.readDelivery(key);
    const d = decide(prev);
    if (!d.ok) return { claimed: false, previous: prev, exhausted: !!d.exhausted };
    const attempts = ((prev && prev.attempts) || 0) + 1;
    this.putDelivery(key, { ...(prev || {}), ...base, state: 'sending', claimedAt: now, attempts, updatedAt: now });
    return { claimed: true, attempts, previous: prev };
  }

  async mapMessage(messageId, key) {
    this.sql.exec('INSERT INTO messages (message_id, key) VALUES (?, ?) ON CONFLICT(message_id) DO UPDATE SET key = excluded.key', messageId, key);
  }

  async deliveryByMessage(messageId) {
    const r = this.rows('SELECT key FROM messages WHERE message_id = ?', messageId)[0];
    return r ? { key: r.key, data: this.readDelivery(r.key) || {} } : null;
  }

  async deliveriesForAlert(uid, alertId) {
    return this.rows('SELECT data FROM deliveries WHERE uid = ? AND alert_id = ?', uid, alertId).map((r) => JSON.parse(r.data));
  }
}

/** The store as seen by one request: profile and contacts read from Firestore. */
export function withUser(store, uid, profile, contacts) {
  return new Proxy(store, {
    get(target, prop) {
      if (prop === 'getProfile') return async (u) => (u === uid ? profile : null);
      if (prop === 'getContacts') return async (u) => (u === uid ? contacts : []);
      const v = target[prop];
      return typeof v === 'function' ? v.bind(target) : v;
    },
  });
}
