import 'package:cloud_functions/cloud_functions.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'firebase_backend.dart';

/// One contact's answer from the Mlinzi server (Africa's Talking gateway).
class GatewayOutcome {
  const GatewayOutcome(this.contactId, this.state, {this.reason, this.retryable = true, this.attempts = 0});
  final String contactId;
  final GatewayState state;
  final String? reason;
  final bool retryable;
  final int attempts;
}

/// Result of one call. [reason] is set when no contact could be tried at all
/// (no internet, not signed in, backend not deployed...): every queued row
/// then stays queued with that reason.
class GatewayBatch {
  const GatewayBatch(this.outcomes, {this.reason, this.retryable = true});
  final List<GatewayOutcome> outcomes;
  final String? reason;
  final bool retryable;
}

/// Sends SOS alerts through the Mlinzi backend, which pays Africa's Talking.
/// The app holds no gateway credentials: it calls a Firebase function as the
/// signed-in user; the server reads that user's trusted contacts and builds
/// the text itself.
///
/// Off unless the build says so, so nothing calls a backend that is not
/// deployed yet:
///   --dart-define=MLINZI_GATEWAY_URL=`https://mlinzi-sos.<account>.workers.dev`
///        Cloudflare Worker (backend/worker), same callable protocol. Turns the gateway on.
///   --dart-define=MLINZI_GATEWAY=on      Firebase Cloud Functions (backend/functions)
///   --dart-define=MLINZI_FUNCTIONS_EMULATOR=10.0.2.2:5001   (local Firebase emulator)
class SosGateway {
  SosGateway._();

  static const _flag = String.fromEnvironment('MLINZI_GATEWAY', defaultValue: 'off');
  static const _emulator = String.fromEnvironment('MLINZI_FUNCTIONS_EMULATOR');
  static const _region = String.fromEnvironment('MLINZI_FUNCTIONS_REGION', defaultValue: 'europe-west1');

  static const _url = String.fromEnvironment('MLINZI_GATEWAY_URL');

  static bool get enabledInBuild => _flag == 'on' || _url.isNotEmpty;

  /// The Worker address, for the native overdue backstop (app closed).
  static String get workerUrl => _url;

  /// A callable on the Cloudflare Worker when its URL is set, else on Firebase.
  static HttpsCallable _callable(String name, {Duration timeout = const Duration(seconds: 25)}) {
    final options = HttpsCallableOptions(timeout: timeout);
    if (_url.isNotEmpty) {
      final base = _url.endsWith('/') ? _url.substring(0, _url.length - 1) : _url;
      return _fn.httpsCallableFromUrl('$base/$name', options: options);
    }
    return _fn.httpsCallable(name, options: options);
  }

  static FirebaseFunctions? _functions;
  static FirebaseFunctions get _fn {
    final existing = _functions;
    if (existing != null) return existing;
    final created = FirebaseFunctions.instanceFor(region: _region);
    if (_emulator.contains(':')) {
      final parts = _emulator.split(':');
      created.useFunctionsEmulator(parts.first, int.tryParse(parts.last) ?? 5001);
    }
    return _functions = created;
  }

  static Future<bool> _online() async {
    try {
      final links = await Connectivity().checkConnectivity();
      return links.any((l) => l != ConnectivityResult.none);
    } catch (_) {
      return true; // unknown: let the call decide
    }
  }

  /// Why the gateway cannot be tried right now, or null when it can.
  static Future<String?> blocker() async {
    if (!enabledInBuild) return 'gateway_off';
    if (!FirebaseBackend.enabled) return 'firebase_unavailable';
    if (FirebaseBackend.user == null) return 'not_signed_in';
    if (!await _online()) return 'no_internet';
    return null;
  }

  static Future<GatewayBatch> send({
    required SosAlert alert,
    required List<String> contactIds,
    required String distress,
    required bool french,
  }) async {
    final blocked = await blocker();
    if (blocked != null) return GatewayBatch(const [], reason: blocked, retryable: blocked != 'gateway_off');
    try {
      final res = await _callable('sendSosAlert').call<Map<String, dynamic>>({
        'alertId': alert.id,
        'createdAt': alert.createdAt.millisecondsSinceEpoch,
        'lat': alert.latitude,
        'lon': alert.longitude,
        'accuracy': alert.accuracy,
        'distress': distress,
        'lang': french ? 'fr' : 'en',
        'alertType': alert.alertType == 'journey_overdue' ? 'overdue' : alert.alertType,
        'tzOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
        'contactIds': contactIds,
        'source': 'app',
      });
      return _parse(res.data);
    } on FirebaseFunctionsException catch (e) {
      debugPrint('MlinziGateway error ${e.code}: ${e.message}');
      return GatewayBatch(const [], reason: _reason(e.code, e.message), retryable: e.code != 'invalid-argument');
    } catch (e) {
      debugPrint('MlinziGateway error $e');
      return const GatewayBatch([], reason: 'gateway_unreachable');
    }
  }

  /// A follow-up for an SOS the server already has: a live position update
  /// (`kind: 'location'`, numbered by [seq]) or the all-clear (`kind: 'safe'`).
  /// The server builds the text and never texts the same (alert, kind, seq,
  /// contact) twice, so repeating a call cannot duplicate a message.
  static Future<GatewayBatch> sendUpdate({
    required String alertId,
    required String kind,
    int seq = 0,
    double? lat,
    double? lon,
    double? accuracy,
    required DateTime at,
    required bool french,
    required List<String> contactIds,
  }) async {
    final blocked = await blocker();
    if (blocked != null) return GatewayBatch(const [], reason: blocked, retryable: blocked != 'gateway_off');
    try {
      final res = await _callable('sendAlertUpdate', timeout: const Duration(seconds: 20)).call<Map<String, dynamic>>({
        'alertId': alertId,
        'kind': kind,
        'seq': seq,
        'lat': lat,
        'lon': lon,
        'accuracy': accuracy,
        'atMs': at.millisecondsSinceEpoch,
        'lang': french ? 'fr' : 'en',
        'tzOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
        'contactIds': contactIds,
      });
      return _parse(res.data);
    } on FirebaseFunctionsException catch (e) {
      debugPrint('MlinziGateway update error ${e.code}: ${e.message}');
      final reason = e.code == 'failed-precondition'
          ? 'gateway_${e.message ?? 'refused'}' // gateway_alert_unknown / gateway_alert_ended
          : _reason(e.code, e.message);
      return GatewayBatch(const [], reason: reason, retryable: e.code != 'invalid-argument');
    } catch (e) {
      debugPrint('MlinziGateway update error $e');
      return const GatewayBatch([], reason: 'gateway_unreachable');
    }
  }

  /// Latest per-contact state (picks up delivery reports).
  static Future<GatewayBatch> status(String alertId) async {
    final blocked = await blocker();
    if (blocked != null) return GatewayBatch(const [], reason: blocked);
    try {
      final res = await _callable('sosStatus').call<Map<String, dynamic>>({'alertId': alertId});
      return _parse(res.data);
    } catch (_) {
      return const GatewayBatch([], reason: 'gateway_unreachable');
    }
  }

  /// Tells the server to stop sending for this alert. Best effort.
  static Future<void> cancel(SosAlert alert) async {
    if (await blocker() != null) return;
    try {
      await _callable('sendSosAlert').call<Map<String, dynamic>>({'alertId': alert.id, 'cancel': true});
    } catch (_) {}
  }

  static GatewayBatch _parse(Map<String, dynamic>? data) {
    final rows = (data?['results'] as List?) ?? const [];
    final outcomes = <GatewayOutcome>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final state = GatewayState.values.asNameMap()[raw['state']] ??
          (raw['state'] == 'sending' ? GatewayState.sending : GatewayState.failed);
      outcomes.add(GatewayOutcome(
        '${raw['contactId']}',
        state,
        reason: raw['reason'] as String?,
        retryable: raw['retryable'] != false,
        attempts: (raw['attempts'] as num?)?.toInt() ?? 0,
      ));
    }
    final reason = data?['reason'] as String?;
    return GatewayBatch(outcomes, reason: outcomes.isEmpty ? (reason ?? (data?['cancelled'] == true ? 'cancelled' : null)) : null);
  }

  static String _reason(String code, [String? message]) => switch (code) {
        'unavailable' when message == 'gateway_not_configured' => 'gateway_not_configured',
        'unavailable' when message == 'contacts_unavailable' => 'contacts_unavailable',
        'unauthenticated' => 'not_signed_in',
        'not-found' => 'gateway_not_deployed',
        'resource-exhausted' => 'rate_limited',
        'invalid-argument' => 'gateway_rejected',
        'deadline-exceeded' => 'gateway_timeout',
        'unavailable' => 'gateway_unreachable',
        _ => 'gateway_error',
      };
}
