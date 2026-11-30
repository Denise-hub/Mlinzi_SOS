# Mlinzi SOS — notes for Claude Code (VS Code)

Flutter personal-safety app (SOS SMS to trusted contacts, journey monitoring). APT3065 project of Denise Maombi.
Continue from the existing code. Never recreate the project, redesign the UI, or add features without approval.

## Rules
- Preserve all source, Firebase config (`android/app/google-services.json`, `firebase/`), user data and backups.
- Backups: `_backups/source_2026-11-15_1900_EAT/` (latest source, with SHA256SUMS), `_backups/sos_fix_20261114/`, `_backups/before_theme_backend_2026-11-12.tgz`. Never modify or delete.
- No `flutter clean`, dependency resets or source changes to work around emulator/display problems. Ask before anything destructive.
- Do not use Android Studio to launch or manage the emulator. Work from the VS Code terminal.
- Do not trigger a real SOS or send SMS while inspecting the app.

## Environment (verified 26–27 Nov 2026)
- Flutter: `C:\Users\user\flutter` (stable). Android SDK: `C:\Users\user\AppData\Local\Android\Sdk`.
- adb and emulator work. cmdline-tools (avdmanager/sdkmanager): not yet verified.
- AVD: `Pixel_7`, Android 16 / API 36.1, Google Play x86_64, 2 GB RAM. Do not create a duplicate.
- GPU: Intel Iris Xe (driver 32.0.101.7088).
- Package / activity: `com.mlinzi.mlinzi_sos/com.mlinzi.mlinzi_sos.MainActivity`.
- App renders with Skia/OpenGL: Impeller is disabled in AndroidManifest.xml, and MainActivity uses `RenderMode.texture`. Both were set on purpose on 12 Nov. Leave them.

## VS Code workflow (set up and verified 27 Nov 2026, 14:53 EAT)
- Claude's shell here is a Linux sandbox that sees this folder; it is NOT the Windows terminal. Windows commands run as VS Code tasks
  (`.vscode/tasks.json` -> `tools/vscode/*.ps1`); each writes its output to `tools/vscode/logs/*.log` for Claude to read.
  Claude can only click (not type) in VS Code / terminals.
- Run tasks: Terminal > Run Task > "Mlinzi: ...". 1 Check environment, 2 Stop emulator (graceful, then force), 2b Fit window, 3 Start Pixel_7 (ANGLE), 4 flutter run (terminal), 5 Save Flutter log.
- Debug: Run and Debug > "Mlinzi SOS (debug, Pixel_7)" (`.vscode/launch.json`, deviceId emulator-5554). Hot reload = save (`dart.flutterHotReloadOnSave`) or the lightning button; verified "Reloaded ... in 449ms".
- VS Code extensions Dart-Code.flutter + dart-code v3.146.0 installed 27 Nov (approved).
- Old batch runner (`tools/claude/runner2.bat`) closed 27 Nov; do not use it.

## Emulator findings
- CORRECTION 28 Nov: emulator 36.5.10 rejects `-gpu angle_indirect` ("not valid, switching to 'auto'"). What works is effectively `-gpu auto` (host GPU, Iris Xe). Task 3 still passes angle_indirect; it falls back to auto. A crash dialog at start can be a leftover report from an earlier instance: choose Don't send.
- `-gpu auto/host`: black screen. `swiftshader_indirect`: displays but slow, froze. Do not use either.
- 27 Nov ~14:05 `Pixel_7.ini` and `Pixel_7.avd\config.ini` were found deleted (cause unknown; `Medium_Phone.ini` also missing). Recreated 14:41 with approval from `hardware-qemu.ini`
  (API 36.1 Google Play x86_64, 1080x2400, 420 dpi, 2 GB, 4 cores). AVD data was intact. Script: `tools/vscode/repair_pixel7_config.ps1` (never overwrites).
- Window fit: screen is 1280x672 logical (150% scaling); `Pixel_7.avd\emulator-user.ini` set to scale 0.255 on the right side.
- config.ini keeps `hw.gpu.mode=auto`, so always start via task 3 or the Flutter device picker entry "Pixel_7 (ANGLE / DirectX)" (custom emulator in `.vscode/settings.json`), not plain "Pixel 7".
- Android Studio launches the emulator embedded (`-qt-hide-window`); that caused the earlier hidden-window problem. Don't use it.
- Relaunching with `am start` while the app is open can detach the Flutter engine. Use force-stop, then one clean start.
- The stack trace printed on every back navigation is the app's own `_NavLog.didPop` logger (main.dart:194), not an error.
- Flutter warns the Impeller opt-out is deprecated and Gradle warns about Kotlin-plugin migration (firebase_auth, firebase_core). Warnings only; not changed.

## Emergency alert system (27 Nov 2026, approved by Denise; source backup `_backups/before_sos_queue_2026-11-27.tgz`)
- Plan + field test plan: claude.ai doc "Mlinzi SOS - Offline Emergency Alerts" (tab 2 = Kenya/DRC test plan).
- `backend/` (own firebase.json; root Firebase config untouched): Cloud Functions `sendSosAlert`, `sosStatus`,
  `createUssdLinkCode`, `atDeliveryReport`, `atUssd`. Africa's Talking key only as a Firebase secret. 21 unit tests pass
  (`cd backend/functions && npm test`). NOT deployed: needs Blaze plan + approval. Sandbox only until approved.
- App: SOS row saved to SQLite before the GPS wait (`_recordEarly`); DB v2 adds `gateway_deliveries` (additive).
  `lib/services/sos_gateway.dart` (off unless `--dart-define=MLINZI_GATEWAY=on`), `lib/services/sos_queue.dart`
  (shared queue + background entry `sosQueueMain`), `SosQueueWorker.kt` (WorkManager, every 15 min + on network,
  survives reboot, skips while app on screen). SIM retries: 16 attempts / 24 h; gateway: 8 / 48 h. "I'm safe" stops all.
  Status screen: LOCALLY SAVED / QUEUED / SUBMITTED / DELIVERED / FAILED per contact, with a line per channel.
- Process-wide duplicate guard in `SmsKit.send` (same delivery id at most once per 60 s).
- `analysis_options.yaml` now excludes `_backups/**`, `backend/**` (their old copies produced ~468 false errors).
- Known pre-existing test failure: `test/live_features_test.dart` "location update ... map link" expects the old
  `https://` / `±` format; `alert_text.dart` changed before 27 Nov. Not touched.

## 28 Nov: Africa's Talking primary, SIM fallback (approved; backup `_backups/before_gateway_first_2026-11-28.tgz`)
- `_dispatch`: gateway first (contacts pushed to Firestore, one pass, max 20 s), then SIM only for contacts the gateway
  has not taken (`_gatewayCovered`: sending/submitted/delivered). Later gateway passes run `_simFallback`.
  Neither route retries a contact the other already reached (`sent_by_phone`). Composer fallback only when gateway is off.
- Emulator (`DeviceBridge.isEmulator`, native Build check): SIM SMS and USSD call-back never used; old SIM rows shown
  as "not sent (emulator)"; alert screen explains. Gateway is real from the emulator (internet).
- Gateway launch config: "Mlinzi SOS (debug, Africa's Talking gateway ON)". Deploy tasks "Backend: B1..B7" (B6 deploy only
  after Denise approves). Live config template `backend/functions/.env.mlinzi-sos-goma.example`.
- Auth fix verified at start-up (enabled=true while configCheck=false); explicit sign-in/registration still to verify with Denise.

## 28 Nov (14:00–15:00): one route for every message (approved; backup `_backups/before_unified_routing_2026-11-28.tgz`)
- SOS, live location updates and "I am safe" all go Africa's Talking first (`sendSosAlert` / new `sendAlertUpdate`),
  SIM only for contacts the server did not take, never after a gateway timeout, never on the emulator.
  Router: `MockSession._routeFollowUp`; result per route in `FollowUpResult` (models.dart).
- Emulator SIM block is at the lowest level: Dart `DeviceBridge.sendSms/openSmsComposer/runUssd` and native
  `SmsKit.send/sendQuiet/openComposer`, `FreeCallBack.run` (`DeviceKind.isEmulator`) return `emulator_no_sim`.
- Server not deployed (`gateway_not_deployed`): rows stay queued, retried every 15 min (`SosQueue.notDeployedRetry`);
  a new SOS or a user retry is tried at once (`force`).
- Status wording: "Saved on this phone" when nothing left; "Alert message" (not "Message sent"); ended before
  anything left = "Ended by you" / contacts "STOPPED – NOT SENT".
- Still SIM-only: native overdue-journey backstop (`SafetyAlarmReceiver`, app killed). Blocked on the emulator.
- VS Code tasks added: 10 SOS trace (copies app DB + logcat, read-only), 11 move emulator GPS.
- 17:30: "I am safe – end the alert" now also shows on any alert still open after live sharing stops (2 h)
  (`MockSession.alertStillOpen`, `endEmergency(alertId:)`), so a queued SOS can always be stopped.
- Verified retry pace 14:49:27 -> 15:04:30. The emulator froze when the PC locked (guest clock stuck at 15:42):
  fixed with tasks 2 (stop), 2b (fit window), 3b (start). Test alerts 13:56 and 14:31 are ended; SIM rows 0.

## 28 Nov evening: Cloudflare Workers gateway (approved; backup `_backups/before_worker_2026-11-28.tgz`)
- Denise has no Blaze plan ($30 prepayment). New backend `backend/worker/` (see its README) reuses
  `backend/functions/src` unchanged; `backend/functions` itself untouched. 14 worker tests pass, bundle 42 KiB,
  runs in local workerd (task W3: health ok, no/forged token 401, bad webhook token 403).
- App: `MLINZI_GATEWAY_URL` (from `config/gateway.json`, launch "Mlinzi SOS (debug, Cloudflare gateway)") switches
  `SosGateway` to `httpsCallableFromUrl`. Overdue alerts send `alertType: overdue` + reason
  (`overdueReason`, `SosQueue.distressFor`).
- App closed at an overdue deadline: native ESCALATE -> `OverdueWorker` (headless Dart `overdueMain`,
  gateway first, writes `gatewayCovered` into the plan) + `ESCALATE_SIM` alarm at +2 min (SIM only for the
  others, never on the emulator, skipped when the app is on screen).
- Never put secrets in files: W5/W6/W7 prompt for them. Deploy (W4) only with approval.

## Next steps
1. Sign in on the emulator, add +1 555 521 5554 (the emulator itself) as a test contact, run SOS: check statuses,
   force-stop the app, confirm `MlinziQueue` worker logs, reboot.
2. Verify Please Call Me code on a real Safaricom SIM (`*130*` vs `*140*`).
3. Africa's Talking sandbox + local Firebase emulator test (needs Denise's sandbox API key in `backend/functions/.secret.local`).
4. Sign-in needs internet on the emulator (Firebase project `mlinzi-sos-goma`).

## Project state (15 Nov 2026, 19:00 EAT source)
- Implemented: Firebase email sign-in, SQLite storage, up to 3 contacts, SOS (hold, countdown, one SMS per contact, honest delivery status), USSD free call-back, journey monitoring with check-in and overdue SMS, FR/EN, light/dark.
- Never tested on a real phone with a SIM: real SMS delivery, dual-SIM path, background tracking. The last 15 Nov edits (MlinziBridge.kt, mock_session.dart) have never been run on the Infinix.
- IMPLEMENTATION.md is dated 8 Nov and does not describe the 14–15 Nov work.

## Cloudflare gateway deployed (28 Nov 2026, 21:12 EAT)
- Workers Builds: repo Denise-hub/Mlinzi_SOS, branch main, root `backend/worker`, deploy `npx wrangler deploy`. Every push to main redeploys.
- Live: build 335717da, commit b5117a3, version a5cf3949-5071-4be4-9415-fc6bcfd3306c, URL https://mlinzi-sos.denmaombi.workers.dev
- Bindings verified in build log: GATEWAY Durable Object, FIREBASE_PROJECT_ID, AT_ENV=live, AT_SENDER_ID="".
- /health: atConfigured=false, webhookConfigured=false (no secrets yet). Unauthenticated callables → 401, wrong webhook token → 403.
- config/gateway.json now holds the URL (local; commit with task "Git: G3 Commit gateway URL config, push").
- Cloud container and device shell cannot reach workers.dev (egress allowlist); test from the built-in browser or the PC.
- Still to do: secrets W5–W7 (user types them), AT delivery-report URL, in-app SOS test only with the user's approval.
