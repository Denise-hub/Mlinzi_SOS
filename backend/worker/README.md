# Mlinzi SOS gateway (Cloudflare Workers)

This Worker does the same job as `backend/functions` (Firebase Cloud Functions) without
needing a Google Cloud billing account. It reuses the SOS logic in `../functions/src`
unchanged: SOS processing and duplicate prevention (`sos.js`), location updates and the
all-clear (`updates.js`), the Africa's Talking client (`at.js`), message text (`message.js`),
phone formatting (`phone.js`) and delivery reports.

| Part | File |
|---|---|
| HTTP and the Firebase callable protocol | `src/app.js` (the app calls it with `httpsCallableFromUrl`) |
| Firebase ID token check (RS256, Google keys, aud/iss/exp) | `src/auth.js` (Web Crypto, no service account) |
| Profile and trusted contacts | `src/firestore.js`, read as the signed-in user so the Firestore rules still apply |
| Delivery tracking, duplicate prevention, statuses | `src/sql_store.js`, in one SQLite Durable Object (`Gateway`) |
| Audit log of Africa's Talking answers | `src/gateway.js` (numbers masked, never the key) |
| Africa's Talking API key, username, webhook token | Cloudflare secrets, never in files |

Endpoints:

- `POST /sendSosAlert`, `POST /sendAlertUpdate`, `POST /sosStatus` with
  `Authorization: Bearer <Firebase ID token>`
- `POST /atDeliveryReport?token=<AT_WEBHOOK_TOKEN>`
- `GET /health`, which reports whether the gateway is configured, never the values

A message is marked `submitted` only when Africa's Talking accepts it (status 100 to 102)
and `delivered` only after a delivery report with `Success`. A status never moves backwards.

## Sandbox copy

`wrangler.toml` also defines `mlinzi-sos-sandbox`, a separate Worker with its own address,
data and key, which talks to the Africa's Talking Sandbox. It is deployed only by hand:

```powershell
npx wrangler deploy --env sandbox
npx wrangler secret put AT_API_KEY --env sandbox
```

Workers Builds deploys only the live Worker.

## VS Code tasks (Terminal > Run Task)

- W0 to W4: Node.js check, Wrangler install and tests, local run, Cloudflare login, deploy
- W5, W6, W7: the `AT_USERNAME`, `AT_API_KEY` and `AT_WEBHOOK_TOKEN` secrets, typed by you and never logged
- W6b: replace the live API key through a Windows password box
- W8 health check, W9 live logs
- S1, S2: deploy the Sandbox copy and set its key

## App settings

`config/gateway.json` holds `MLINZI_GATEWAY_URL`, the
`https://mlinzi-sos.<subdomain>.workers.dev` address. Use the launch configuration
"Mlinzi SOS (debug, Cloudflare gateway)".

In the Africa's Talking dashboard, under SMS > Callback URLs > Delivery Reports, set
`https://mlinzi-sos.<subdomain>.workers.dev/atDeliveryReport?token=<AT_WEBHOOK_TOKEN>`.

## Free plan limits (November 2026)

100,000 requests a day, 10 ms of CPU per request (network waits are not counted), 50
external subrequests per request (one SOS uses about 4) and 5 GB of Durable Object storage.
Requests fail past these limits; move to Workers Paid ($5 a month) once real users depend on it.

## Tests

`npm test` (Node 22) uses an SQLite store through `node:sqlite`, real RSA-signed tokens and
simulated Africa's Talking and Firestore servers. It makes no network calls and sends no SMS.
