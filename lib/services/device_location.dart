import 'package:geolocator/geolocator.dart';

import '../models/models.dart';

class DeviceFix {
  const DeviceFix({required this.status, this.latitude, this.longitude});

  final LocationStatus status;
  final double? latitude;
  final double? longitude;

  bool get hasFix => status == LocationStatus.available && latitude != null && longitude != null;
}

class DeviceLocation {
  /// Reads the device once. A failure stays unavailable and never invents a coordinate.
  static Future<DeviceFix> read({bool request = false}) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return const DeviceFix(status: LocationStatus.unavailable);
      var permission = await Geolocator.checkPermission();
      if (request && permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const DeviceFix(status: LocationStatus.denied);
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return const DeviceFix(status: LocationStatus.unavailable);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return DeviceFix(
        status: LocationStatus.available,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return const DeviceFix(status: LocationStatus.unavailable);
    }
  }
}
