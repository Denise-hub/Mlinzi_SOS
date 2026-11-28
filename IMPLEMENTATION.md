# Mlinzi SOS — implementation report

The phone is no longer a screen-only preview. Profile, contacts, alerts, journeys and settings are stored in SQLite. SOS sends a real SMS through Android’s `SmsManager`. A journey records GPS movement, and a safety alarm can notify trusted contacts if arrival is not confirmed. Sign-in is Firebase email and password. There is no demo account and no on-device password login.

This was checked with `flutter analyze`, the widget and unit tests, and a debug Android build. It was **not** checked on a phone with a SIM card. An emulator cannot prove that an SMS arrived or that background location keeps running after the screen locks.

## What works without extra accounts

- French by default, English in Réglages.
- Register and sign in with an email and password through Firebase Authentication. A new account needs internet. Email verification is sent and does not block SOS.
- A person who already signed in on this phone can open the app again without internet. Firebase Auth keeps the session, and the profile, contacts, alerts and journeys stay in SQLite. A different account clears that local data.
- Up to three trusted contacts, saved immediately.
- Editable distress message, grace period (5, 10, 15 or 30 minutes) and a 150 m arrival radius.
- SOS from Home or Urgence: two-second hold, five-second cancel. Cancel writes a cancelled alert and does not send SMS.
- After the countdown, the app asks for the SMS permission, reads GPS once if it can, saves the alert, then hands one SMS per contact to the phone. The text has the name, the distress message, the time, and a Google Maps link when coordinates exist.
- Per-contact status: accepted by the phone, failed, or delivery receipt when the network sends one. “Envoyé” is not treated as delivered.
- Call and Message on the alert screen open the dialler or the SMS composer. They are a fallback, not proof of delivery.
- Start Journey from Home: destination in Goma or a typed name, distance in kilometres, duration in minutes, expected arrival, optional purpose, and an explicit tracking consent.
- If the public OSRM service answers, distance and duration can be filled in. If it does not, the typed numbers are kept.
- While a journey is active, GPS points that look like noise or jumps are ignored. Distance travelled is the sum of accepted steps, not the straight line from the start.
- The journey screen separates distance travelled (GPS), expected distance (typed or route estimate), estimated remaining (expected minus travelled), and straight-line distance to the destination.
- Offline, the map is replaced with a short notice. The journey can still start, and SMS still uses the cellular network.
- At the expected time, or earlier if the phone is inside the arrival radius with a usable fix, the app asks “Êtes-vous arrivé en sécurité ?”. It does not mark the journey complete from GPS alone.
- “Je suis en sécurité” stores the arrival time, stops tracking, and cancels the alarm.
- “J’ai besoin d’aide” starts the SOS flow with the destination and expected arrival in the SMS.
- If there is still no confirmation when the grace period ends, an overdue SMS is sent once. The Android alarm can do this even if the Flutter screen is gone, using the plan file written at the start of the journey. Opening the app again copies that result into SQLite.
- A persistent notification is requested while tracking is on. Tracking is started only after consent and only for an active journey.

## What still needs you

1. **Firebase Authentication.** `android/app/google-services.json` is the Mlinzi project `mlinzi-sos-goma`. Email/password must be enabled in that project’s Authentication settings before a new account can be created. Until then the sign-in screen reports that authentication is unavailable. Local SOS and journeys still work after a real sign-in.
2. **Deploy** `firebase/firestore.rules`. Each user can read and write only `users/{their uid}` and the contacts, alerts, journeys, locations, check-ins and settings underneath it.
3. **A real phone and a SIM.** Grant SMS, location, notifications, and “allow all the time” if you want tracking to continue in the background. On Android 12 and later, exact alarms may also need to be allowed; otherwise the safety alarm is inexact.
4. **Play Store.** Google restricts `SEND_SMS`. A sideloaded or debug build can send SMS after the user grants the permission. A Play listing would need an exemption or a different distribution path. This build is not a Play release.
5. **Force-stop.** If Android force-stops the app, the foreground location service stops. The next time the app opens, an unfinished journey is loaded from SQLite and tracking starts again. A force-stop can also drop alarms.

## Node receiver

`server/` is unchanged and is not called by the app. Firestore is the cloud copy. Keeping a second inbox would duplicate alerts. The Node page can still be used in a lab if something posts to it by hand.

## Files

- `lib/data/app_database.dart` — SQLite schema version 1, plus an in-memory store for widget tests.
- `lib/state/mock_session.dart` — the same session object the screens already used, now backed by the database, SMS and the journey monitor.
- `lib/services/device_bridge.dart`, `distance_track.dart`, `alert_text.dart`, `journey_monitor.dart`, `route_estimate.dart`
- `lib/services/firebase_backend.dart` — Auth, password reset, verification email, and the Firestore paths from the brief.
- `android/app/src/main/kotlin/com/mlinzi/mlinzi_sos/MlinziBridge.kt` — SMS and alarms.
- `android/app/src/main/kotlin/com/mlinzi/mlinzi_sos/SafetyAlarmReceiver.kt` — arrival notification, overdue SMS, boot reschedule.
- `android/app/src/main/AndroidManifest.xml` — SMS, background location, foreground service, notifications, boot, exact alarm.
- `firebase/firestore.rules`
- Screens touched for the live journey, SOS status, settings, sign-in reset and register note: `journey_setup_screen.dart`, `journey_screen.dart`, `countdown_screen.dart`, `alert_status_screen.dart`, `home_screen.dart`, `settings_screen.dart`, `sign_in_screen.dart`, `register_screen.dart`, `activity_screen.dart`, `history_screen.dart`.

## Checks

- `flutter analyze`: no issues.
- `flutter test`: distance filtering, remaining-distance maths, SOS text, and the widget tests. The sign-in test checks that the development account is gone.
- Debug APK: `build\app\outputs\flutter-apk\app-debug.apk` built successfully.

Not checked, because they need a device: a real SMS leaving the phone, a delivery receipt, screen-off tracking for a full journey, boot recovery, and Firestore after a Firebase project exists.
