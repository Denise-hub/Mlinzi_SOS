import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'distance_track.dart';

typedef FixCallback = void Function(Position position, double addedMetres, double totalMetres);
typedef TickCallback = void Function();

/// Listens to GPS only while a journey or an emergency is explicitly active.
///
/// On Android a foreground-service notification keeps updates flowing with the
/// screen off; it disappears as soon as [stop] is called. Updates are every
/// few seconds so the map moves like a live ride, with a small distance
/// filter so a phone lying still does not drain the battery.
class JourneyMonitor {
  JourneyMonitor({required this.onFix, required this.onTick});

  final FixCallback onFix;
  final TickCallback onTick;

  final DistanceTrack track = DistanceTrack();
  StreamSubscription<Position>? _positions;
  Timer? _ticker;
  bool running = false;
  String _mode = '';

  /// Current purpose: `journey`, `emergency` or empty.
  String get mode => _mode;

  Future<void> start({
    double travelled = 0,
    required String mode,
    required String title,
    required String text,
    bool resetTrack = true,
  }) async {
    if (running && _mode == mode) return;
    await stop();
    if (resetTrack) track.reset(travelled);
    running = true;
    _mode = mode;
    _ticker = Timer.periodic(const Duration(seconds: 10), (_) => onTick());
    try {
      _positions = Geolocator.getPositionStream(locationSettings: _settings(title, text)).listen(
        (position) {
          final added = track.add(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracy: position.accuracy,
            at: position.timestamp,
          );
          onFix(position, added, track.metres);
        },
        onError: (Object error) => debugPrint('Location stream: $error'),
      );
    } catch (error) {
      debugPrint('Location stream unavailable: $error');
    }
  }

  Future<void> stop() async {
    running = false;
    _mode = '';
    _ticker?.cancel();
    _ticker = null;
    await _positions?.cancel();
    _positions = null;
  }

  LocationSettings _settings(String title, String text) {
    if (!kIsWeb && Platform.isAndroid) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
        intervalDuration: const Duration(seconds: 4),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: title,
          notificationText: text,
          notificationChannelName: 'Mlinzi',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5);
  }
}
