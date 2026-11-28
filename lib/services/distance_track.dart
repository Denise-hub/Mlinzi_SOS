import 'dart:math' as math;

/// Accepts GPS fixes and adds only movement that is plausible.
/// A straight line from the start is never reported as distance travelled.
class DistanceTrack {
  DistanceTrack({this.metres = 0});

  double metres;
  _Fix? _last;

  /// Starts a new track, optionally continuing from a saved distance.
  void reset([double from = 0]) {
    metres = from;
    _last = null;
  }

  /// Returns the metres added for this fix. Zero means the fix was ignored.
  double add({
    required double latitude,
    required double longitude,
    required double accuracy,
    required DateTime at,
  }) {
    final current = _Fix(latitude, longitude, accuracy, at);
    final previous = _last;
    if (previous == null) {
      _last = current;
      return 0;
    }
    final seconds = at.difference(previous.at).inMilliseconds / 1000.0;
    if (seconds < 2) return 0;
    final moved = haversineMetres(
      previous.latitude,
      previous.longitude,
      latitude,
      longitude,
    );
    // A poor fix that moves less than its own error is noise, not travel.
    if (accuracy > 65 && moved < accuracy) return 0;
    if (moved < 10) return 0;
    // Faster than 180 km/h is treated as a GPS jump.
    if (moved / seconds > 50) return 0;
    metres += moved;
    _last = current;
    return moved;
  }
}

class _Fix {
  const _Fix(this.latitude, this.longitude, this.accuracy, this.at);
  final double latitude;
  final double longitude;
  final double accuracy;
  final DateTime at;
}

double haversineMetres(double lat1, double lon1, double lat2, double lon2) {
  const earth = 6371000.0;
  final p1 = lat1 * math.pi / 180;
  final p2 = lat2 * math.pi / 180;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLon = (lon2 - lon1) * math.pi / 180;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(p1) * math.cos(p2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return earth * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// Remaining distance is the expected total minus travelled distance.
/// It is an estimate, never a fresh GPS measurement.
double? estimatedRemainingMetres({
  required double? expectedMetres,
  required double travelledMetres,
}) {
  if (expectedMetres == null || expectedMetres <= 0) return null;
  final left = expectedMetres - travelledMetres;
  return left < 0 ? 0 : left;
}

String formatKilometres(double metres) {
  final km = metres / 1000;
  if (km >= 10) return km.toStringAsFixed(1);
  return km.toStringAsFixed(2);
}

/// Human-friendly distance: metres below 1 km, kilometres above.
String formatDistance(double metres, {required String kmUnit}) {
  if (metres < 1000) return '${metres.round()} m';
  return '${formatKilometres(metres)} $kmUnit';
}
