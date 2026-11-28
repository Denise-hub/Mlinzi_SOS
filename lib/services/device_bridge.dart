import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Talks to the Android side for SMS, alarms, and the Firebase config flag.
/// On a test or desktop run the channel is missing and every call fails soft.
class DeviceBridge {
  DeviceBridge._();

  static const _channel = MethodChannel('com.mlinzi/device');
  /// Quick calls (flags, file paths). A cold engine can take a moment.
  static const _wait = Duration(seconds: 3);

  /// Handing a message to SmsManager can take a few seconds on a busy radio.
  /// A timeout here must not be mistaken for a failure that is then re-sent.
  static const _sendWait = Duration(seconds: 12);

  static Future<T?> _call<T>(Future<T?> future, {Duration wait = _wait}) {
    return future.timeout(wait);
  }

  /// Keeps an Android WorkManager job alive while any SOS still has a channel
  /// to try: every 15 minutes, again as soon as a network connects, and after
  /// a reboot. Runs with the app closed (SosQueueWorker.kt -> sosQueueMain).
  static Future<bool> scheduleSosQueue() async {
    try {
      return await _call(_channel.invokeMethod<bool>('scheduleSosQueue')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> cancelSosQueue() async {
    try {
      await _call(_channel.invokeMethod<bool>('cancelSosQueue'));
    } catch (_) {}
  }

  static bool? _emulator;

  /// True on the Android emulator, whose SIM and mobile network are simulated:
  /// SMS from it never reach a real phone. Cached after the first answer.
  /// Error returned by every SIM route on the emulator (SMS, composer, USSD).
  static const emulatorBlocked = 'emulator_no_sim';

  static Future<bool> isEmulator() async {
    final known = _emulator;
    if (known != null) return known;
    try {
      final value = await _call(_channel.invokeMethod<bool>('isEmulator')) ?? false;
      return _emulator = value;
    } catch (_) {
      return false; // unknown: treat as a real phone (never hides a real route)
    }
  }

  static Future<bool> firebaseConfigured() async {
    try {
      return await _call(_channel.invokeMethod<bool>('firebaseConfigured')) ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the phone SMS app with every contact and the message filled in.
  /// `opened` means the app appeared. It does not mean a message was sent.
  static Future<SmsHandoff> openSmsComposer({
    required List<String> phones,
    required String body,
  }) async {
    if (await isEmulator()) {
      debugPrint('MlinziSms composer blocked: emulator (simulated SIM)');
      return const SmsHandoff(submitted: false, error: emulatorBlocked);
    }
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>('openSmsComposer', {
        'phones': phones,
        'body': body,
      }).timeout(const Duration(seconds: 8));
      final opened = raw?['opened'] == true;
      return SmsHandoff(
        submitted: false,
        opened: opened,
        error: opened ? null : (raw?['error'] as String? ?? 'no_sms_app'),
      );
    } on MissingPluginException {
      return const SmsHandoff(submitted: false, error: 'sms_unavailable');
    } catch (error) {
      final text = error.toString();
      return SmsHandoff(
        submitted: false,
        error: text.contains('Timeout') ? 'no_sms_app' : text,
      );
    }
  }

  /// Asks Android to hand the text to the cellular SMS stack.
  /// `submitted` means the phone accepted it. It is not a delivery receipt.
  static Future<SmsHandoff> sendSms({
    required String id,
    required String phone,
    required String body,
  }) async {
    // Hard stop for every SIM SMS route: the emulator's SIM is simulated.
    if (await isEmulator()) {
      debugPrint('MlinziSms blocked: emulator (simulated SIM) id=$id');
      return const SmsHandoff(submitted: false, error: emulatorBlocked);
    }
    try {
      final raw = await _call(
        _channel.invokeMethod<Map<Object?, Object?>>('sendSms', {
          'id': id,
          'phone': phone,
          'body': body,
        }),
        wait: _sendWait,
      );
      final ok = raw?['ok'] == true;
      return SmsHandoff(
        submitted: ok,
        error: ok ? null : (raw?['error'] as String? ?? 'send_failed'),
      );
    } on MissingPluginException {
      return const SmsHandoff(submitted: false, error: 'sms_unavailable');
    } on TimeoutException {
      // The radio may still send it; the sent-receipt will settle the state.
      return const SmsHandoff(submitted: false, pending: true, error: 'timeout');
    } catch (error) {
      return SmsHandoff(submitted: false, error: error.toString());
    }
  }

  /// MCC+MNC and country of the SIM used for SMS, e.g. ("63902", "ke").
  static Future<SimInfo> simInfo() async {
    try {
      final raw = await _call(_channel.invokeMethod<Map<Object?, Object?>>('simInfo'));
      return SimInfo(
        mccMnc: raw?['mccMnc'] as String? ?? '',
        country: (raw?['country'] as String? ?? '').toUpperCase(),
        operator: raw?['operator'] as String? ?? '',
      );
    } catch (_) {
      return const SimInfo(mccMnc: '', country: '', operator: '');
    }
  }

  /// Runs one single-step USSD code in the background (Android 8+).
  /// ok only when the network answered.
  static Future<CallBackResult> runUssd(String code) async {
    if (await isEmulator()) return const CallBackResult(ok: false, error: emulatorBlocked);
    try {
      final raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('runUssd', {'code': code})
          .timeout(const Duration(seconds: 35));
      return CallBackResult(
        ok: raw?['ok'] == true,
        response: raw?['response'] as String?,
        error: raw?['error'] as String?,
      );
    } on MissingPluginException {
      return const CallBackResult(ok: false, error: 'unsupported_android');
    } catch (_) {
      return const CallBackResult(ok: false, error: 'ussd_timeout');
    }
  }

  static Future<List<SmsReceipt>> drainReceipts() async {
    try {
      final raw = await _call(_channel.invokeMethod<List<Object?>>('drainReceipts'));
      if (raw == null) return const [];
      return [
        for (final item in raw)
          if (item is Map)
            SmsReceipt(
              id: item['id'] as String? ?? '',
              kind: item['kind'] as String? ?? '',
              ok: item['ok'] == true,
              error: item['error'] as String?,
            ),
      ];
    } on MissingPluginException {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<bool> scheduleSafety({
    required int checkAt,
    required int remindAt,
    required int escalateAt,
  }) async {
    try {
      final ok = await _call(_channel.invokeMethod<bool>('scheduleSafety', {
        'checkAt': checkAt,
        'remindAt': remindAt,
        'escalateAt': escalateAt,
      }));
      return ok ?? true;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> cancelSafety() async {
    try {
      await _call(_channel.invokeMethod<void>('cancelSafety'));
    } catch (_) {}
  }

  static Future<File?> safetyFile() async {
    try {
      final dir = await getApplicationSupportDirectory().timeout(_wait);
      return File('${dir.path}${Platform.pathSeparator}mlinzi_safety.json');
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeSafetyPlan(Map<String, Object?> plan) async {
    final file = await safetyFile();
    if (file == null) return;
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(plan));
  }

  /// The journey safety plan the native alarm uses (null when there is none).
  static Future<Map<String, Object?>?> readSafetyPlan() async {
    try {
      final file = await safetyFile();
      if (file == null || !await file.exists()) return null;
      final raw = jsonDecode(await file.readAsString());
      return raw is Map ? raw.map((k, v) => MapEntry('$k', v)) : null;
    } catch (_) {
      return null;
    }
  }

  /// Adds fields to the plan (read-modify-write), e.g. which phones the
  /// gateway took, so the native SIM fallback skips them.
  static Future<void> updateSafetyPlan(Map<String, Object?> patch) async {
    final plan = await readSafetyPlan();
    if (plan == null) return;
    await writeSafetyPlan({...plan, ...patch});
  }

  static Future<void> clearSafetyPlan() async {
    try {
      await _call(_channel.invokeMethod<void>('clearSafetyNotices'));
    } catch (_) {}
    final file = await safetyFile();
    if (file == null || !await file.exists()) return;
    await file.delete();
  }

  static Future<Map<String, Object?>?> readNativeResult() async {
    try {
      final dir = await getApplicationSupportDirectory().timeout(_wait);
      final file = File('${dir.path}${Platform.pathSeparator}mlinzi_native_result.json');
      if (!await file.exists()) return null;
      final raw = jsonDecode(await file.readAsString());
      await file.delete();
      if (raw is Map<String, Object?>) return raw;
      if (raw is Map) return raw.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {}
    return null;
  }
}

class SmsHandoff {
  const SmsHandoff({required this.submitted, this.opened = false, this.pending = false, this.error});

  /// The call timed out; the message may still leave the phone.
  final bool pending;

  /// True only when SmsManager accepted a real send.
  final bool submitted;

  /// True when the SMS app opened with the text filled in. The user still has to press send.
  final bool opened;
  final String? error;
}

class SmsReceipt {
  const SmsReceipt({required this.id, required this.kind, required this.ok, this.error});
  final String id;
  final String kind;
  final bool ok;
  final String? error;
}

class CallBackResult {
  const CallBackResult({required this.ok, this.response, this.error});
  final bool ok;
  final String? response;
  final String? error;
}

class SimInfo {
  const SimInfo({required this.mccMnc, required this.country, required this.operator});
  final String mccMnc;
  final String country;
  final String operator;
}
