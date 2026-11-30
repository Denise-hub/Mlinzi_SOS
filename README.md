# Mlinzi SOS

Mlinzi SOS is an Android personal-safety app built with Flutter. A long press on the SOS
button sends an alert with the user's name, the time and a map link to up to three trusted
contacts. Journey mode alerts the same contacts if the user does not confirm arrival in time.

The app opens in French; English is available in Settings. Mlinzi is not an emergency
service. It does not contact the police, an ambulance or any organisation, and it does not
guarantee a rescue.

En bref : application Android discrète pour Goma. Elle prévient 2 à 3 contacts de confiance
avec l’heure, un message prédéfini et la dernière position connue. Ce n’est pas un service de
secours : l’application n’appelle pas la police, une ambulance ou une organisation humanitaire,
et ne garantit pas un sauvetage.

## Features

- SOS: press and hold, a five-second countdown, then the alert goes to every trusted contact.
- Live location: a new position every 5 minutes while moving (15 minutes when still), for up to two hours.
- Journey monitoring: an arrival check, a reminder and an automatic alert if the journey is overdue.
- "I am safe": ends an alert, with or without a message to contacts.
- Offline first: every alert is saved on the phone (SQLite) before anything is sent and is
  retried automatically, including in the background.
- Honest statuses: "Sent" appears only when the network or Africa's Talking accepted the
  message, and "Delivered" only when a delivery report confirms it.
- Demonstration mode (emulator only): walks through the full alert flow for presentations
  without sending anything. Every screen in this mode is labelled "Demo".

## How alerts are sent

| Situation | Route |
|---|---|
| Internet available | SMS through Africa's Talking via the Mlinzi gateway (no airtime needed) |
| Gateway cannot reach a contact | The phone's own SMS, for that contact only |
| No route available | Saved and retried; free 112/999 call and, in Kenya, a free "Please Call Me" |
| Android emulator | Gateway only; the emulator's simulated SIM is never used |
| Demonstration mode | Nothing is sent; statuses are simulated and labelled "Demo" |

A contact never receives the same alert through both routes.

## Project layout

```
Flutter app  --(Firebase ID token)-->  Cloudflare Worker  -->  Africa's Talking SMS API
  | SQLite offline queue                  | Durable Object (SQLite): delivery tracking
  +-- Firebase Auth + Firestore  <--------+ reads the user's own trusted contacts
```

- `lib/`: the Flutter app (screens, state, offline queue in `services/sos_queue.dart`).
- `android/`: native SMS, alarms and background workers (Kotlin).
- `backend/worker/`: the SMS gateway on Cloudflare Workers. See its README.
- `backend/functions/`: the same gateway for Firebase Cloud Functions (needs the Blaze plan; not deployed).
- `firebase/firestore.rules`: each user can read and write only their own data.
- `server/`: an early Express prototype, no longer used.

## Requirements

- Flutter (stable) and the Android SDK
- Node.js 22, for the gateway and its tests
- A Firebase project with Email/Password sign-in and Firestore
- A Cloudflare account (free plan) and an Africa's Talking live account with SMS credit

## Running the app

1. Download `google-services.json` from the Firebase console (Project settings > Android app)
   and place it in `android/app/`. It is not stored in this repository.
2. Set the gateway address in `config/gateway.json`:
   ```json
   { "MLINZI_GATEWAY_URL": "https://mlinzi-sos.<your-subdomain>.workers.dev" }
   ```
   An empty value builds the app without the gateway.
3. Run:
   ```powershell
   flutter pub get
   flutter run --dart-define-from-file=config/gateway.json
   ```

On the emulator, demonstration mode is switched on and off in Settings. It is not available
on a real phone.

## Deploying the gateway

Cloudflare Workers Builds deploys the `mlinzi-sos` Worker from this repository (branch
`main`, root directory `backend/worker`, deploy command `npx wrangler deploy`), so every push
to `main` redeploys it. To deploy by hand, run from `backend/worker/`:

```powershell
npm install
npm test
npx wrangler login
npx wrangler deploy
```

The Africa's Talking credentials are Cloudflare secrets. Set them once; they are kept across
deploys:

```powershell
npx wrangler secret put AT_USERNAME
npx wrangler secret put AT_API_KEY
npx wrangler secret put AT_WEBHOOK_TOKEN
```

Each command asks for the value and Cloudflare stores it encrypted. Never put these values
in source files, commits or logs.

In the Africa's Talking dashboard, set the SMS delivery-report URL to:

```
https://mlinzi-sos.<your-subdomain>.workers.dev/atDeliveryReport?token=<AT_WEBHOOK_TOKEN>
```

`GET /health` reports whether the gateway is configured without revealing any value.

## Testing

```powershell
flutter analyze
flutter test
cd backend/worker; npm test
cd ../functions; npm test
```

The backend tests use real signed tokens and an SQLite database, with simulated Africa's
Talking and Firestore servers. They never send SMS.

## Security

- The app holds no SMS credentials. The gateway accepts only requests carrying a valid
  Firebase ID token, reads contacts with that user's own permissions and builds the message
  text itself.
- Delivery reports are accepted only with the secret webhook token.
- Africa's Talking credentials exist only as Cloudflare secrets.
- The gateway log records Africa's Talking's answer for each number with the number masked;
  it never records the API key.

## Status

Tested on the Android emulator and with the backend test suites. Through the live gateway,
Africa's Talking accepts the requests, but Safaricom currently rejects messages from the
shared default sender (status 406, UserInBlacklist). A registered transactional sender ID
for Mlinzi is the planned fix. Delivery through the phone's own SIM, dual-SIM handling and
background overdue alerts still need to be confirmed on a physical phone.
