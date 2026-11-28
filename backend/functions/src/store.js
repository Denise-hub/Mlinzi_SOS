'use strict';

/*
 * Storage used by the SOS logic. Two implementations with the same methods:
 * FirestoreStore (production / emulator) and MemoryStore (unit tests).
 *
 * Server-only collections (the existing rules only open users/{uid}/..., so
 * clients cannot read or write these):
 *   gatewayAlerts/{uid}__{alertId}, gatewayDeliveries/{key},
 *   gatewayMessages/{messageId}, ussdLinks/{phone}, ussdLinkCodes/{code}, ussdRate/{phone}
 */

class MemoryStore {
  constructor({ profiles = {}, contacts = {} } = {}) {
    this.profiles = profiles; this.contacts = contacts;
    this.alerts = new Map(); this.deliveries = new Map(); this.messages = new Map();
    this.links = new Map(); this.codes = new Map(); this.rate = new Map();
  }
  async getProfile(uid) { return this.profiles[uid] || null; }
  async getContacts(uid) { return this.contacts[uid] || []; }
  async getAlert(uid, alertId) { return this.alerts.get(`${uid}__${alertId}`) || null; }
  async saveAlert(uid, alertId, data) {
    const k = `${uid}__${alertId}`;
    this.alerts.set(k, { ...(this.alerts.get(k) || { uid, alertId }), ...data });
  }
  async countAlertsSince(uid, since) {
    return [...this.alerts.values()].filter((a) => a.uid === uid && (a.receivedAt || 0) >= since).length;
  }
  async alertIdForTag(uid, tag, since) {
    const hit = [...this.alerts.values()].find((a) => a.uid === uid && a.tag === tag && (a.receivedAt || 0) >= since);
    return hit ? hit.alertId : null;
  }
  async writeDelivery(key, patch) { this.deliveries.set(key, { ...(this.deliveries.get(key) || {}), ...patch }); }
  async claimDelivery(key, now, decide, base) {
    const prev = this.deliveries.get(key) || null;
    const d = decide(prev);
    if (!d.ok) return { claimed: false, previous: prev, exhausted: !!d.exhausted };
    const attempts = ((prev && prev.attempts) || 0) + 1;
    this.deliveries.set(key, { ...base, ...(prev || {}), state: 'sending', claimedAt: now, attempts, updatedAt: now });
    return { claimed: true, attempts, previous: prev };
  }
  async mapMessage(messageId, key) { this.messages.set(messageId, key); }
  async deliveryByMessage(messageId) {
    const key = this.messages.get(messageId);
    return key ? { key, data: this.deliveries.get(key) || {} } : null;
  }
  async deliveriesForAlert(uid, alertId) {
    return [...this.deliveries.values()].filter((d) => d.uid === uid && d.alertId === alertId);
  }
  async createLinkCode(uid, code, expiresAt) { this.codes.set(code, { uid, expiresAt }); }
  async takeLinkCode(code, now) {
    const c = this.codes.get(code); this.codes.delete(code);
    return c && c.expiresAt >= now ? c.uid : null;
  }
  async linkPhone(phone, uid, now) { this.links.set(phone, { uid, linkedAt: now }); }
  async uidForPhone(phone) { const l = this.links.get(phone); return l ? l.uid : null; }
  async countUssdSince(phone, since) { return (this.rate.get(phone) || []).filter((t) => t >= since).length; }
  async recordUssd(phone, { at }) { this.rate.set(phone, [...(this.rate.get(phone) || []), at].slice(-20)); }
}

class FirestoreStore {
  constructor(db) { this.db = db; }
  async getProfile(uid) { const s = await this.db.collection('users').doc(uid).get(); return s.exists ? s.data() : null; }
  async getContacts(uid) {
    const q = await this.db.collection('users').doc(uid).collection('trustedContacts').get();
    return q.docs.map((d) => ({ id: d.id, ...d.data() }));
  }
  alertRef(uid, alertId) { return this.db.collection('gatewayAlerts').doc(`${uid}__${alertId}`); }
  async getAlert(uid, alertId) { const s = await this.alertRef(uid, alertId).get(); return s.exists ? s.data() : null; }
  async saveAlert(uid, alertId, data) { await this.alertRef(uid, alertId).set({ uid, alertId, ...data }, { merge: true }); }
  async countAlertsSince(uid, since) {
    const q = await this.db.collection('gatewayAlerts').where('uid', '==', uid).get();
    return q.docs.filter((d) => (d.get('receivedAt') || 0) >= since).length;
  }
  async alertIdForTag(uid, tag, since) {
    const q = await this.db.collection('gatewayAlerts').where('uid', '==', uid).where('tag', '==', tag).get();
    const hit = q.docs.find((d) => (d.get('receivedAt') || 0) >= since);
    return hit ? hit.get('alertId') : null;
  }
  async writeDelivery(key, patch) { await this.db.collection('gatewayDeliveries').doc(key).set(patch, { merge: true }); }
  async claimDelivery(key, now, decide, base) {
    const ref = this.db.collection('gatewayDeliveries').doc(key);
    return this.db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const prev = snap.exists ? snap.data() : null;
      const d = decide(prev);
      if (!d.ok) return { claimed: false, previous: prev, exhausted: !!d.exhausted };
      const attempts = ((prev && prev.attempts) || 0) + 1;
      tx.set(ref, { ...base, state: 'sending', claimedAt: now, attempts, updatedAt: now }, { merge: true });
      return { claimed: true, attempts, previous: prev };
    });
  }
  async mapMessage(messageId, key) { await this.db.collection('gatewayMessages').doc(messageId).set({ key }); }
  async deliveryByMessage(messageId) {
    const m = await this.db.collection('gatewayMessages').doc(messageId).get();
    if (!m.exists) return null;
    const key = m.get('key');
    const d = await this.db.collection('gatewayDeliveries').doc(key).get();
    return { key, data: d.exists ? d.data() : {} };
  }
  async deliveriesForAlert(uid, alertId) {
    const q = await this.db.collection('gatewayDeliveries').where('uid', '==', uid).where('alertId', '==', alertId).get();
    return q.docs.map((d) => d.data());
  }
  async createLinkCode(uid, code, expiresAt) { await this.db.collection('ussdLinkCodes').doc(code).set({ uid, expiresAt }); }
  async takeLinkCode(code, now) {
    const ref = this.db.collection('ussdLinkCodes').doc(code);
    return this.db.runTransaction(async (tx) => {
      const s = await tx.get(ref);
      if (!s.exists) return null;
      tx.delete(ref);
      return s.get('expiresAt') >= now ? s.get('uid') : null;
    });
  }
  async linkPhone(phone, uid, now) { await this.db.collection('ussdLinks').doc(phone).set({ uid, linkedAt: now }); }
  async uidForPhone(phone) { const s = await this.db.collection('ussdLinks').doc(phone).get(); return s.exists ? s.get('uid') : null; }
  async countUssdSince(phone, since) {
    const s = await this.db.collection('ussdRate').doc(phone).get();
    return ((s.exists && s.get('times')) || []).filter((t) => t >= since).length;
  }
  async recordUssd(phone, { at }) {
    const ref = this.db.collection('ussdRate').doc(phone);
    await this.db.runTransaction(async (tx) => {
      const s = await tx.get(ref);
      const times = ((s.exists && s.get('times')) || []).concat(at).slice(-20);
      tx.set(ref, { times });
    });
  }
}

module.exports = { MemoryStore, FirestoreStore };
