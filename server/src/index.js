import express from 'express';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { acknowledge, getAlert, listAlerts, upsertAlert } from './store.js';

const app = express();
const port = Number(process.env.PORT || 8787);
const publicDir = path.join(path.dirname(fileURLToPath(import.meta.url)), '../public');

app.disable('x-powered-by');
app.use(express.json({ limit: '8kb' }));
app.use((req, res, next) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  if (req.method === 'OPTIONS') return res.status(204).end();
  next();
});
app.use(express.static(publicDir));

app.get('/api/sante', (_req, res) => {
  res.json({ ok: true, lang: 'fr', service: 'Mlinzi SOS' });
});

app.get('/api/alertes', async (_req, res) => {
  res.json(await listAlerts());
});

app.get('/api/alertes/:id', async (req, res) => {
  const alert = await getAlert(req.params.id);
  if (!alert) {
    return res.status(404).json({ erreur: 'Alerte introuvable' });
  }
  res.json(alert);
});

app.post('/api/alertes', async (req, res) => {
  const { id, message } = req.body || {};
  if (!id || !message) {
    return res.status(400).json({ erreur: 'id et message requis' });
  }
  const saved = await upsertAlert(req.body);
  res.status(201).json({ ok: true, id: saved.id, statut: saved.status });
});

app.post('/api/alertes/:id/vu', async (req, res) => {
  const saved = await acknowledge(req.params.id);
  if (!saved) {
    return res.status(404).json({ erreur: 'Alerte introuvable' });
  }
  res.json({ ok: true, statut: saved.status });
});

app.listen(port, '0.0.0.0', () => {
  console.log(`Mlinzi SOS JS prêt sur http://localhost:${port} (français par défaut)`);
});
