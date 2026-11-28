# Mlinzi SOS gateway — Cloudflare Workers (free plan)

Same job as `backend/functions` (Firebase Cloud Functions, kept untouched), without
the Google Cloud billing account. The SOS logic in `../functions/src` is reused
unchanged: SOS processing and duplicate prevention (`sos.js`), location updates and
the all-clear (`updates.js`), the Africa's Talking client (`at.js`), server-built
message text (`message.js`), phone formatting (`phone.js`), delivery reports.

| Piece | Where |
|---|---|
| HTTP + Firebase callable protocol | `src/app.js` (the app keeps using `cloud_functions`, via `httpsCallableFromUrl`) |
| Firebase ID-token check (RS256, Google keys, aud/iss/exp) | `src/auth.js` (Web Crypto, no service account) |
| Profile + trusted contacts | `src/firestore.js` — read from the existing Firestore **as the signed-in user**, so the existing security rules still apply |
| Delivery tracking, duplicate prevention, statuses | `src/sql_store.js` in one SQLite Durable Object (`Gateway`) |
| Africa's Talking API key, username, webhook token | Cloudflare secrets (never in files) |

Endpoints: `POST /sendSosAlert`, `POST /sendAlertUpdate`, `POST /sosStatus` (callable,
`Authorization: Bearer <Firebase ID token>`), `POST /atDeliveryReport?token=<AT_WEBHOOK_TOKEN>`,
`GET /health` (shows whether it is configured, never the values).

Truthful states: `submitted` only when Africa's Talking accepted the message (status 100–102),
`delivered` only from an Africa's Talking delivery report (`Success`), never moved backwards.

## VS Code tasks (Terminal > Run Task)
- W0 check Node.js · W1 install Wrangler + tests + bundle check · W3 run locally + probe (no SMS)
- W2 Cloudflare login (browser) · **W4 deploy (only after approval)**
- W5/W6/W7 secrets `AT_USERNAME`, `AT_API_KEY`, `AT_WEBHOOK_TOKEN` (you type them; nothing is logged)
- W8 health check · W9 live logs (10 min)

## App
`config/gateway.json` → `MLINZI_GATEWAY_URL` (the `https://mlinzi-sos.<subdomain>.workers.dev` address),
launch config "Mlinzi SOS (debug, Cloudflare gateway)".

Africa's Talking dashboard → SMS → Callback URLs → Delivery Reports:
`https://mlinzi-sos.<subdomain>.workers.dev/atDeliveryReport?token=<AT_WEBHOOK_TOKEN>`

## Free-plan limits (Nov 2026)
100,000 requests/day, 10 ms CPU per request (network waits not counted), 50 external
subrequests per request (one SOS uses ~4), Durable Objects SQLite 5 GB. Past a limit,
requests fail: move to Workers Paid ($5/month) once real users depend on it.

## Tests
`npm test` (Node 22): SQLite store via `node:sqlite`, real RSA-signed tokens, fake
Africa's Talking and Firestore servers. No network, no SMS.
