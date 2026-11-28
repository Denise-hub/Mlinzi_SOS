# Mlinzi SOS backend (Africa's Talking)

Server side of the emergency alert gateway. The Flutter app never holds gateway credentials.

| Function | Type | Purpose |
| --- | --- | --- |
| `sendSosAlert` | callable (signed-in) | Texts the caller's **server-stored** trusted contacts. Text built on the server. Idempotent per alert + contact; max 8 attempts; max 10 new alerts/hour/user. Mlinzi pays. |
| `sendAlertUpdate` | callable (signed-in) | Follow-ups for an SOS the server already has: live position update (`kind: location`, numbered) or all-clear (`kind: safe`). Same contacts and server-built text; each (alert, kind, number, contact) is texted at most once. Refused (`failed-precondition`) when the SOS never reached the server. |
| `sosStatus` | callable | Per-contact state: `sending`, `submitted`, `delivered`, `failed` (+ reason, retryable). |
| `createUssdLinkCode` | callable | 6-digit code, valid 10 min, that the app dials once (`*CODE*7*<code>#`) to link the SIM for USSD. |
| `atDeliveryReport` | HTTPS `?token=` | Africa's Talking delivery reports -> `delivered` / `failed`. Never downgrades `delivered`. |
| `atUssd` | HTTPS `?token=` | Africa's Talking USSD callback. App dials `*CODE*9*TAG*LAT*LON*ACC#` (digits only). Feature phones get a menu. |

Statuses are honest: `submitted` means Africa's Talking accepted the message; only a delivery report makes it `delivered`.

## Run the tests (no account needed)

    cd backend/functions && npm install && npm test

## Local emulator with the free Africa's Talking sandbox (no money spent)

1. Create a free account at africastalking.com, open the **Sandbox** app, copy its API key.
2. `cp .secret.local.example .secret.local` and put the key in `AT_API_KEY`, and any long random string in `AT_WEBHOOK_TOKEN`.
3. `cp .env.example .env.local` (keeps `AT_USERNAME=sandbox`, `AT_ENV=sandbox`).
4. `npm install -g firebase-tools` then, from `backend/`, `firebase emulators:start --only functions,firestore,auth`.
5. Sandbox SMS only appear in the Africa's Talking simulator (phone numbers you add there). No real phone receives them.

## Going live (needs approval and money)

- Firebase **Blaze** plan (Cloud Functions + Secret Manager are not available on Spark).
- Africa's Talking live account + wallet top-up; optional sender ID.
- Toll-free (postpaid) USSD code per network; Kenya indicative KES 145,000 setup + KES 70,000/month (Safaricom).
- Set delivery-report and USSD callback URLs in the Africa's Talking dashboard, each with `?token=<AT_WEBHOOK_TOKEN>`.
- Not until approved: `firebase deploy --only functions:mlinzi-sos` (from `backend/`).
