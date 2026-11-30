import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../models/models.dart';
import 'alert_text.dart';
import 'app_prefs.dart';
import 'device_bridge.dart';
import 'firebase_backend.dart';
import 'sos_gateway.dart';

/// Persistent SOS queue. Everything it needs is in SQLite (alerts, per-contact
/// SIM rows, gateway rows) and the prefs file (SIM attempt counts), so it can
/// run in the app or, with the app closed, in a background engine started by
/// Android WorkManager (see SosQueueWorker.kt). WorkManager keeps the job
/// across reboots.
class SosQueue {
  SosQueue(this.db);

  final AppDatabase db;

  /// SIM SMS: each failed attempt is free; a success uses the user's credit once.
  static const maxSimAttempts = 16;
  static const simWindow = Duration(hours: 24);

  /// Gateway (Mlinzi pays): the server also caps attempts at 8 per contact.
  static const maxGatewayAttempts = 8;
  static const gatewayWindow = Duration(hours: 48);

  static const noAnswerAfter = Duration(seconds: 90);

  /// While the Mlinzi server function is not deployed, every call answers
  /// "not found". Rows stay queued (they go out once it is live) but are only
  /// tried again every 15 minutes instead of on every pass.
  static const notDeployedRetry = Duration(minutes: 15);

  static bool waitingForDeploy(GatewayDelivery g, DateTime now) =>
      (g.reason == 'gateway_not_deployed' || g.reason == 'gateway_not_configured') &&
      now.difference(g.updatedAt) < notDeployedRetry;

  static bool simRetryable(String? error) {
    if (error == null) return true;
    return error == 'no_confirmation' || error == 'timeout' || error.startsWith('result_');
  }

  /// Alerts the user ended ("I'm safe"): nothing more may be sent for them.
  static bool isEnded(String alertId) {
    final raw = AppPrefs.get('endedAlerts');
    return raw is List && raw.contains(alertId);
  }

  static Future<void> markEnded(String alertId) async {
    final raw = AppPrefs.get('endedAlerts');
    final list = raw is List ? raw.map((e) => '$e').toList() : <String>[];
    if (list.contains(alertId)) return;
    list.add(alertId);
    await AppPrefs.set('endedAlerts', list.length > 200 ? list.sublist(list.length - 200) : list);
  }

  static bool alertOpen(SosAlert alert, Duration window, DateTime now) =>
      !isEnded(alert.id) &&
      alert.status != AlertStatus.cancelled &&
      alert.status != AlertStatus.composed &&
      !alert.cancelled &&
      now.difference(alert.createdAt) <= window;

  static Map<String, int> attemptsFromPrefs() {
    final raw = AppPrefs.get('smsAttempts');
    final out = <String, int>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (k is String && v is num) out[k] = v.toInt();
      });
    }
    return out;
  }

  /// What the server puts after `SOS <name>:`. An overdue journey says where the
  /// user was going and when they were expected; an SOS uses the user's message.
  static String distressFor(SosAlert alert, JourneyRecord? journey, String profileDistress, {required bool french}) {
    if (alert.alertType == 'journey_overdue' && journey != null) {
      return overdueReason(destination: journey.destination, expectedArrival: journey.expectedArrival, french: french);
    }
    return profileDistress;
  }

  /// Overdue journey with the app closed (native alarm -> OverdueWorker ->
  /// overdueMain). Records the overdue alert like the app would and sends it
  /// through the gateway now. Returns the phones the gateway took, so the
  /// native SIM fallback never texts them too.
  Future<List<String>> runOverdue(Map<String, Object?> plan) async {
    if (!SosGateway.enabledInBuild) return const [];
    // Demonstration mode (test devices only): a background overdue alert sends nothing real.
    if (AppPrefs.get('demoMode') == true && await DeviceBridge.isEmulator()) return const [];
    final journeyId = plan['journeyId'] as String?;
    final alertId = plan['alertId'] as String? ?? (journeyId == null ? null : 'overdue-$journeyId');
    if (journeyId == null || alertId == null) return const [];
    final journey = (await db.loadJourneys()).where((j) => j.id == journeyId).firstOrNull;
    if (journey == null || journey.phase == 'completed') return const [];
    final all = await db.loadContacts();
    final targets = journey.contactIds.isEmpty ? all : all.where((c) => journey.contactIds.contains(c.id)).toList();
    if (targets.isEmpty) return const [];
    var alert = (await db.loadAlerts()).where((a) => a.id == alertId).firstOrNull;
    if (alert == null) {
      final points = await db.loadPoints(journeyId);
      final last = points.isEmpty ? null : points.last;
      final lat = (last?['lat'] as num?)?.toDouble();
      final lon = (last?['lon'] as num?)?.toDouble();
      alert = SosAlert(
        id: alertId,
        createdAt: DateTime.now(),
        message: plan['message'] as String? ?? '',
        status: AlertStatus.pending,
        location: lat != null && lon != null ? LocationStatus.available : LocationStatus.unavailable,
        simulated: false,
        latitude: lat,
        longitude: lon,
        journeyId: journeyId,
        alertType: 'journey_overdue',
      );
      await db.saveAlert(alert);
    }
    if (isEnded(alert.id)) return const [];
    await queueGateway(alert, targets);
    await runGateway(onlyAlertId: alert.id, force: true);
    final taken = (await db.loadGatewayDeliveries()).where((g) =>
        g.alertId == alert!.id &&
        (g.state == GatewayState.submitted || g.state == GatewayState.delivered || g.state == GatewayState.sending));
    return [for (final g in taken) g.phone];
  }

  /// Creates a queued gateway row per contact (no network call). Safe to repeat.
  Future<void> queueGateway(SosAlert alert, List<TrustedContact> targets) async {
    if (!SosGateway.enabledInBuild) return;
    final existing = {
      for (final g in await db.loadGatewayDeliveries())
        if (g.alertId == alert.id) g.contactId: g,
    };
    for (final c in targets) {
      if (existing.containsKey(c.id)) continue;
      await db.saveGatewayDelivery(GatewayDelivery(
        alertId: alert.id,
        contactId: c.id,
        contactName: c.name,
        phone: c.phone,
        state: GatewayState.queued,
        reason: null,
        updatedAt: DateTime.now(),
      ));
    }
  }

  /// One gateway pass over open rows (all alerts, or one). Returns true when
  /// something is still waiting for a later try.
  /// [force]: a retry the user asked for; ignores the 15-minute wait.
  Future<bool> runGateway({String? onlyAlertId, bool force = false}) async {
    if (!SosGateway.enabledInBuild) return false;
    final now = DateTime.now();
    final alerts = {for (final a in await db.loadAlerts()) a.id: a};
    final rows = await db.loadGatewayDeliveries();
    final byAlert = <String, List<GatewayDelivery>>{};
    for (final g in rows) {
      if (onlyAlertId != null && g.alertId != onlyAlertId) continue;
      byAlert.putIfAbsent(g.alertId, () => []).add(g);
    }
    final profile = await db.loadProfile();
    final journeys = {for (final j in await db.loadJourneys()) j.id: j};
    // Contacts already reached (or being reached) by the phone's SIM.
    final simByContact = <String, AlertDelivery>{
      for (final d in await db.loadDeliveries()) '${d.alertId}/${d.contactId}': d,
    };
    var stillOpen = false;
    for (final entry in byAlert.entries) {
      final alert = alerts[entry.key];
      if (alert == null) continue;
      if (!alertOpen(alert, gatewayWindow, now)) {
        for (final g in entry.value.where((g) => g.open)) {
          await db.saveGatewayDelivery(g.copyWith(
            state: GatewayState.failed,
            retryable: false,
            reason: isEnded(alert.id)
                ? 'ended_by_user'
                : (alert.cancelled || alert.status == AlertStatus.cancelled ? 'cancelled' : 'expired'),
            updatedAt: now,
          ));
        }
        continue;
      }
      final due = <GatewayDelivery>[];
      for (final g in entry.value.where((g) => g.open && g.attempts < maxGatewayAttempts)) {
        if (g.state == GatewayState.sending && now.difference(g.updatedAt) <= const Duration(minutes: 2)) continue;
        if (!force && waitingForDeploy(g, now)) continue;
        final sim = simByContact['${g.alertId}/${g.contactId}'];
        if (sim != null &&
            (sim.sendStatus == DeliveryState.submitted || sim.deliveryStatus == DeliveryState.delivered)) {
          // The SIM fallback already reached this contact: never text twice.
          await db.saveGatewayDelivery(g.copyWith(
              state: GatewayState.failed, reason: 'sent_by_phone', retryable: false, updatedAt: now));
          continue;
        }
        if (sim != null && sim.sendStatus == DeliveryState.pending) continue; // SIM send in flight
        due.add(g);
      }
      // Marked before the call: a slow call must not let the SIM text them too.
      for (final g in due) {
        await db.saveGatewayDelivery(g.copyWith(state: GatewayState.sending, updatedAt: now));
      }
      final awaitingReport = entry.value.any((g) => g.state == GatewayState.submitted);
      if (due.isEmpty && !awaitingReport) {
        // Nothing due right now (waiting 15 min for the server, or a send in
        // flight) but still open: keep the timers running so it is tried later.
        if (entry.value.any((g) => g.open && g.attempts < maxGatewayAttempts)) stillOpen = true;
        continue;
      }

      final batch = due.isEmpty
          ? await SosGateway.status(alert.id)
          : await SosGateway.send(
              alert: alert,
              contactIds: due.map((g) => g.contactId).toList(),
              distress: distressFor(
                alert,
                journeys[alert.journeyId],
                profile?.distressMessage ?? '',
                french: (profile?.lang ?? 'fr') != 'en',
              ),
              french: (profile?.lang ?? 'fr') != 'en',
            );
      final answered = {for (final o in batch.outcomes) o.contactId: o};
      for (final g in entry.value) {
        final o = answered[g.contactId];
        GatewayDelivery next;
        if (o != null) {
          // Never move a delivered row backwards.
          if (g.state == GatewayState.delivered) continue;
          next = g.copyWith(
            state: o.state,
            reason: o.reason,
            clearReason: o.reason == null,
            retryable: o.retryable,
            attempts: o.attempts > g.attempts ? o.attempts : g.attempts,
            updatedAt: now,
          );
        } else if (due.any((d) => d.contactId == g.contactId) && (batch.reason != null || batch.outcomes.isEmpty)) {
          // Not tried at all (offline, not signed in...): stays queued, says why.
          next = g.copyWith(
            state: batch.retryable ? GatewayState.queued : GatewayState.failed,
            reason: batch.reason ?? 'gateway_no_answer',
            retryable: batch.retryable,
            updatedAt: now,
          );
        } else {
          continue;
        }
        await db.saveGatewayDelivery(next);
      }
      final after = (await db.loadGatewayDeliveries()).where((g) => g.alertId == alert.id);
      if (after.any((g) => (g.open && g.attempts < maxGatewayAttempts) || g.state == GatewayState.submitted)) {
        stillOpen = true;
      }
    }
    return stillOpen;
  }

  /// SIM pass for when the app is closed: re-sends failed rows, waits for the
  /// radio's receipts, and records them. The app does the same with its own
  /// timers while it is open (MockSession), so this only runs in background.
  Future<bool> runSim({Duration receiptWait = const Duration(seconds: 75)}) async {
    final now = DateTime.now();
    // Simulated SIM on the emulator: nothing sent from it reaches a real phone.
    if (await DeviceBridge.isEmulator()) return false;
    final gatewayTook = {
      for (final g in await db.loadGatewayDeliveries())
        if (g.state == GatewayState.submitted || g.state == GatewayState.delivered || g.state == GatewayState.sending)
          '${g.alertId}/${g.contactId}',
    };
    final alerts = {for (final a in await db.loadAlerts()) a.id: a};
    final attempts = attemptsFromPrefs();
    final pending = <String, AlertDelivery>{};
    var touched = <String>{};
    for (final d in await db.loadDeliveries()) {
      final alert = alerts[d.alertId];
      if (alert == null || !alertOpen(alert, simWindow, now)) continue;
      var row = d;
      if (row.sendStatus == DeliveryState.pending && now.difference(row.updatedAt) > noAnswerAfter) {
        row = row.copyWith(sendStatus: DeliveryState.failed, error: 'no_confirmation', updatedAt: now);
        await db.saveDelivery(row);
        touched.add(row.alertId);
      }
      if (row.sendStatus != DeliveryState.failed || !simRetryable(row.error)) continue;
      if ((attempts[row.id] ?? 1) >= maxSimAttempts) continue;
      if (gatewayTook.contains('${row.alertId}/${row.contactId}')) continue; // no duplicate SMS
      final handoff = await DeviceBridge.sendSms(id: row.id, phone: row.phone, body: alert.message);
      attempts[row.id] = (attempts[row.id] ?? 1) + 1;
      final ok = handoff.submitted || handoff.pending;
      row = row.copyWith(
        sendStatus: ok ? DeliveryState.pending : DeliveryState.failed,
        error: ok ? null : handoff.error,
        updatedAt: DateTime.now(),
      );
      await db.saveDelivery(row);
      touched.add(row.alertId);
      if (ok) pending[row.id] = row;
    }
    await AppPrefs.set('smsAttempts', attempts);

    // Wait for "sent" (and maybe "delivered") receipts from the radio.
    final stop = DateTime.now().add(receiptWait);
    while (pending.isNotEmpty && DateTime.now().isBefore(stop)) {
      await Future<void>.delayed(const Duration(seconds: 3));
      touched = {...touched, ...await applyReceipts(pending)};
    }
    for (final row in pending.values) {
      await db.saveDelivery(row.copyWith(sendStatus: DeliveryState.failed, error: 'no_confirmation', updatedAt: DateTime.now()));
    }
    for (final id in touched) {
      await settle(id);
    }
    final after = await db.loadDeliveries();
    return after.any((d) {
      final alert = alerts[d.alertId];
      return alert != null &&
          alertOpen(alert, simWindow, now) &&
          d.sendStatus == DeliveryState.failed &&
          simRetryable(d.error) &&
          (attempts[d.id] ?? 1) < maxSimAttempts;
    });
  }

  /// Applies radio receipts to SQLite. [waiting] rows are removed once the
  /// network answered. Returns the alert ids that changed.
  Future<Set<String>> applyReceipts(Map<String, AlertDelivery> waiting) async {
    final receipts = await DeviceBridge.drainReceipts();
    final changed = <String>{};
    if (receipts.isEmpty) return changed;
    final rows = {for (final d in await db.loadDeliveries()) d.id: d};
    for (final r in receipts) {
      final current = rows[r.id];
      if (current == null) continue;
      final next = r.kind == 'delivered'
          ? current.copyWith(
              deliveryStatus: r.ok ? DeliveryState.delivered : DeliveryState.failed, error: r.error, updatedAt: DateTime.now())
          : current.copyWith(
              sendStatus: r.ok ? DeliveryState.submitted : DeliveryState.failed, error: r.error, updatedAt: DateTime.now());
      rows[r.id] = next;
      await db.saveDelivery(next);
      waiting.remove(r.id);
      changed.add(next.alertId);
    }
    return changed;
  }

  /// Alert status follows its SIM rows and gateway rows.
  Future<void> settle(String alertId) async {
    final alert = (await db.loadAlerts()).where((a) => a.id == alertId).firstOrNull;
    if (alert == null || alert.status == AlertStatus.composed || alert.status == AlertStatus.cancelled) return;
    final sim = (await db.loadDeliveries()).where((d) => d.alertId == alertId);
    final gw = (await db.loadGatewayDeliveries()).where((g) => g.alertId == alertId);
    final out = sim.any((d) => d.sendStatus == DeliveryState.submitted || d.deliveryStatus == DeliveryState.delivered) ||
        gw.any((g) => g.state == GatewayState.submitted || g.state == GatewayState.delivered);
    final waiting = sim.any((d) => d.sendStatus == DeliveryState.pending || (d.sendStatus == DeliveryState.failed && simRetryable(d.error))) ||
        gw.any((g) => g.open);
    final next = out ? AlertStatus.sent : (waiting ? AlertStatus.pending : AlertStatus.failed);
    if (next != alert.status) await db.saveAlert(alert.copyWith(status: next));
  }

  /// Background run: SIM first (no internet needed), then the gateway.
  Future<bool> runAll() async {
    final simOpen = await runSim();
    var gatewayOpen = false;
    try {
      gatewayOpen = await runGateway();
      for (final g in (await db.loadGatewayDeliveries()).map((g) => g.alertId).toSet()) {
        await settle(g);
      }
    } catch (e) {
      debugPrint('MlinziQueue gateway pass failed: $e');
      gatewayOpen = true;
    }
    if (simOpen || gatewayOpen) {
      await db.saveAudit(AuditEvent(
        id: const Uuid().v4(),
        alertId: 'queue',
        label: 'Nouvel essai automatique en arriere-plan / Automatic background retry',
        at: DateTime.now(),
      ));
    }
    return simOpen || gatewayOpen;
  }
}

/// Entry point for SosQueueWorker (Android WorkManager), with the app closed.
@pragma('vm:entry-point')
Future<void> sosQueueMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  const done = MethodChannel('com.mlinzi/queue');
  var more = true;
  try {
    await AppPrefs.load();
    final db = await AppDatabase.open();
    if (SosGateway.enabledInBuild) await FirebaseBackend.initialize();
    more = await SosQueue(db).runAll();
    debugPrint('MlinziQueue background run finished, more=$more');
  } catch (e, s) {
    debugPrint('MlinziQueue background run failed: $e\n$s');
  }
  try {
    await done.invokeMethod('done', more);
  } catch (_) {}
}

/// Entry point for OverdueWorker: an overdue journey while the app is closed.
@pragma('vm:entry-point')
Future<void> overdueMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  const done = MethodChannel('com.mlinzi/queue');
  var covered = <String>[];
  try {
    await AppPrefs.load();
    final db = await AppDatabase.open();
    if (SosGateway.enabledInBuild) await FirebaseBackend.initialize();
    final plan = await DeviceBridge.readSafetyPlan();
    if (plan != null) covered = await SosQueue(db).runOverdue(plan);
    await DeviceBridge.updateSafetyPlan({'gatewayCovered': covered});
    debugPrint('MlinziOverdue gateway took ${covered.length} contact(s)');
  } catch (e, s) {
    debugPrint('MlinziOverdue failed: $e\n$s');
  }
  try {
    await done.invokeMethod('done', false);
  } catch (_) {}
}
