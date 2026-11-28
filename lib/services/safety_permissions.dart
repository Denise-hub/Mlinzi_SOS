import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// One thing the phone must allow for alerts and journeys to work unattended.
enum SafetyNeed { sms, location, backgroundLocation, notifications, exactAlarm, battery }

class SafetyCheck {
  const SafetyCheck(this.need, this.granted, {this.permanentlyDenied = false});
  final SafetyNeed need;
  final bool granted;
  final bool permanentlyDenied;
}

/// Reads and requests the Android permissions Mlinzi depends on.
/// Every call fails soft so widget tests and desktop runs keep working.
class SafetyPermissions {
  SafetyPermissions._();

  static bool get _android => !kIsWeb && Platform.isAndroid;

  static Permission? _permission(SafetyNeed need) => switch (need) {
        SafetyNeed.sms => Permission.sms,
        SafetyNeed.location => Permission.locationWhenInUse,
        SafetyNeed.backgroundLocation => Permission.locationAlways,
        SafetyNeed.notifications => Permission.notification,
        SafetyNeed.exactAlarm => Permission.scheduleExactAlarm,
        SafetyNeed.battery => Permission.ignoreBatteryOptimizations,
      };

  static Future<List<SafetyCheck>> readAll() async {
    final checks = <SafetyCheck>[];
    for (final need in SafetyNeed.values) {
      checks.add(await read(need));
    }
    return checks;
  }

  static Future<SafetyCheck> read(SafetyNeed need) async {
    if (!_android) return SafetyCheck(need, false);
    try {
      if (need == SafetyNeed.location) {
        final service = await Geolocator.isLocationServiceEnabled();
        final status = await Permission.locationWhenInUse.status;
        return SafetyCheck(need, service && status.isGranted,
            permanentlyDenied: status.isPermanentlyDenied);
      }
      final status = await _permission(need)!.status;
      return SafetyCheck(need, status.isGranted, permanentlyDenied: status.isPermanentlyDenied);
    } catch (_) {
      return SafetyCheck(need, false);
    }
  }

  /// Asks for one permission. Opens the system settings when Android will no
  /// longer show the dialog (permanently denied, exact alarms, battery).
  static Future<bool> request(SafetyNeed need) async {
    if (!_android) return false;
    try {
      if (need == SafetyNeed.location && !await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
        return false;
      }
      if (need == SafetyNeed.backgroundLocation) {
        final foreground = await Permission.locationWhenInUse.request();
        if (!foreground.isGranted) return false;
      }
      final permission = _permission(need)!;
      final current = await permission.status;
      if (current.isGranted) return true;
      if (current.isPermanentlyDenied) {
        await openAppSettings();
        return false;
      }
      final next = await permission.request();
      return next.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> smsGranted() async => (await read(SafetyNeed.sms)).granted;

  static Future<bool>? _smsAsk;

  /// Makes sure SMS can leave the phone without the user pressing anything.
  /// Also asks for phone state so a dual-SIM phone can pick an active SIM.
  /// Concurrent callers share one system dialog instead of failing.
  static Future<bool> ensureSms() {
    return _smsAsk ??= _askSms().whenComplete(() => _smsAsk = null);
  }

  static Future<bool> _askSms() async {
    if (!_android) return false;
    try {
      final statuses = await [Permission.sms, Permission.phone].request();
      return statuses[Permission.sms]?.isGranted ?? false;
    } catch (_) {
      return smsGranted();
    }
  }
}
