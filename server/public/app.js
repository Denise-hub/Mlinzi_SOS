const copy = {
  fr: {
    title: 'Alertes discrètes',
    tagline:
      'Page pour les contacts de confiance. Mlinzi SOS n’est pas un service de secours et ne garantit pas un sauvetage.',
    empty: 'Aucune alerte pour le moment.',
    ack: 'Marquer comme vu',
    seen: 'Vu',
    received: 'Reçue',
    map: 'Ouvrir la position',
    error: 'Réseau indisponible. Réessayez plus tard.',
  },
  en: {
    title: 'Discreet alerts',
    tagline:
      'Trusted-contact page. Mlinzi SOS is not a rescue service and does not guarantee rescue.',
    empty: 'No alerts yet.',
    ack: 'Mark as seen',
    seen: 'Seen',
    received: 'Received',
    map: 'Open location',
    error: 'Network unavailable. Try again later.',
  },
};

let lang = 'fr';

function t() {
  return copy[lang];
}

function applyLang() {
  document.documentElement.lang = lang;
  document.getElementById('title').textContent = t().title;
  document.getElementById('tagline').textContent = t().tagline;
  document.querySelectorAll('[data-lang]').forEach((btn) => {
    btn.classList.toggle('on', btn.dataset.lang === lang);
  });
}

async function loadAlerts() {
  const list = document.getElementById('list');
  const empty = document.getElementById('empty');
  try {
    const res = await fetch('/api/alertes');
    const alerts = await res.json();
    list.innerHTML = '';
    if (!alerts.length) {
      empty.textContent = t().empty;
      return;
    }
    empty.textContent = '';
    for (const alert of alerts) {
      const card = document.createElement('article');
      card.className = 'card';
      const when = new Date(alert.createdAt).toLocaleString(lang === 'fr' ? 'fr-FR' : 'en-GB');
      const map =
        alert.lat != null && alert.lng != null
          ? `<p><a href="https://maps.google.com/?q=${alert.lat},${alert.lng}" target="_blank" rel="noreferrer">${t().map}</a></p>`
          : '';
      const seen = alert.status === 'acknowledged';
      card.innerHTML = `
        <p class="status ${seen ? 'vu' : ''}">${seen ? t().seen : t().received}</p>
        <p>${alert.message}</p>
        <p class="meta">${alert.name || ''} · ${when}</p>
        ${map}
        ${seen ? '' : `<button class="ack" data-id="${alert.id}">${t().ack}</button>`}
      `;
      list.appendChild(card);
    }
  } catch {
    empty.textContent = t().error;
  }
}

document.querySelector('.langs').addEventListener('click', (event) => {
  const btn = event.target.closest('[data-lang]');
  if (!btn) return;
  lang = btn.dataset.lang;
  applyLang();
  loadAlerts();
});

document.getElementById('list').addEventListener('click', async (event) => {
  const btn = event.target.closest('.ack');
  if (!btn) return;
  await fetch(`/api/alertes/${btn.dataset.id}/vu`, { method: 'POST' });
  loadAlerts();
});

applyLang();
loadAlerts();
setInterval(loadAlerts, 15000);
