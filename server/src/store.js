import { mkdir, readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const dataDir = path.join(root, 'data');
const file = path.join(dataDir, 'alerts.json');

async function load() {
  try {
    return JSON.parse(await readFile(file, 'utf8'));
  } catch {
    return { alerts: [] };
  }
}

async function save(db) {
  await mkdir(dataDir, { recursive: true });
  await writeFile(file, JSON.stringify(db), 'utf8');
}

export async function upsertAlert(payload) {
  const db = await load();
  const now = new Date().toISOString();
  const existing = db.alerts.find((item) => item.id === payload.id);
  const alert = {
    id: payload.id,
    createdAt: payload.createdAt || now,
    message: payload.message || '',
    lat: payload.lat ?? null,
    lng: payload.lng ?? null,
    name: payload.name || '',
    contacts: Array.isArray(payload.contacts) ? payload.contacts.slice(0, 3) : [],
    cancelled: Boolean(payload.cancelled),
    status: existing?.status === 'acknowledged' ? 'acknowledged' : 'received',
    updatedAt: now,
  };
  db.alerts = [alert, ...db.alerts.filter((item) => item.id !== alert.id)];
  db.alerts = db.alerts.slice(0, 200);
  await save(db);
  return alert;
}

export async function getAlert(id) {
  const db = await load();
  return db.alerts.find((item) => item.id === id) || null;
}

export async function acknowledge(id) {
  const db = await load();
  const alert = db.alerts.find((item) => item.id === id);
  if (!alert) return null;
  alert.status = 'acknowledged';
  alert.updatedAt = new Date().toISOString();
  await save(db);
  return alert;
}

export async function listAlerts() {
  const db = await load();
  return db.alerts.filter((item) => !item.cancelled).slice(0, 50);
}
