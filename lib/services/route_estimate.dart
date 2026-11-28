import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'distance_track.dart';

/// A road route between two points, from the public OSRM service.
///
/// The public demo server (router.project-osrm.org) works worldwide but has no
/// uptime guarantee and only a driving profile. For production, point
/// [RouteEstimate.baseUrl] at your own OSRM/Valhalla server or a paid router.
class RouteEstimate {
  const RouteEstimate({required this.metres, required this.seconds, this.points = const []});

  static String baseUrl = 'https://router.project-osrm.org';

  final double metres;
  final int seconds;

  /// Road geometry, start to end. Empty when only the summary was requested.
  final List<LatLng> points;

  /// Average speed implied by the route, in metres per second.
  double get speed => seconds <= 0 ? 0 : metres / seconds;

  /// Driving estimate with full geometry. Null when offline or the service fails;
  /// callers keep what the user typed and show a straight line instead.
  static Future<RouteEstimate?> driving({
    required double fromLat,
    required double fromLon,
    required double toLat,
    required double toLon,
    bool geometry = true,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/route/v1/driving/$fromLon,$fromLat;$toLon,$toLat'
      '?overview=${geometry ? 'full' : 'false'}&geometries=geojson',
    );
    try {
      final response = await http
          .get(uri, headers: {'User-Agent': 'MlinziSOS/1.1 (com.mlinzi.mlinzi_sos)'})
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      return parse(response.body);
    } catch (_) {
      return null;
    }
  }

  /// Parses an OSRM `route` response. Public for tests.
  static RouteEstimate? parse(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map || json['code'] != 'Ok') return null;
      final routes = json['routes'];
      if (routes is! List || routes.isEmpty || routes.first is! Map) return null;
      final route = routes.first as Map;
      final metres = (route['distance'] as num?)?.toDouble();
      final seconds = (route['duration'] as num?)?.round();
      if (metres == null || seconds == null || metres <= 0) return null;
      final points = <LatLng>[];
      final geometry = route['geometry'];
      if (geometry is Map && geometry['coordinates'] is List) {
        for (final pair in geometry['coordinates'] as List) {
          if (pair is List && pair.length >= 2) {
            points.add(LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble()));
          }
        }
      }
      return RouteEstimate(metres: metres, seconds: seconds, points: points);
    } catch (_) {
      return null;
    }
  }
}

/// Where the traveller is relative to a route line.
class RouteProgress {
  const RouteProgress({required this.offRouteMetres, required this.remainingMetres, required this.index});

  /// Distance from the traveller to the closest point of the route.
  final double offRouteMetres;

  /// Distance left along the route from the closest point to the end.
  final double remainingMetres;

  /// Index of the route segment that is closest.
  final int index;

  static RouteProgress? of(List<LatLng> route, double lat, double lon) {
    if (route.length < 2) return null;
    var best = double.infinity;
    var bestIndex = 0;
    var bestT = 0.0;
    for (var i = 0; i < route.length - 1; i++) {
      final hit = _project(route[i], route[i + 1], lat, lon);
      if (hit.$1 < best) {
        best = hit.$1;
        bestIndex = i;
        bestT = hit.$2;
      }
    }
    final a = route[bestIndex];
    final b = route[bestIndex + 1];
    final segment = haversineMetres(a.latitude, a.longitude, b.latitude, b.longitude);
    var remaining = segment * (1 - bestT);
    for (var i = bestIndex + 1; i < route.length - 1; i++) {
      remaining += haversineMetres(
        route[i].latitude,
        route[i].longitude,
        route[i + 1].latitude,
        route[i + 1].longitude,
      );
    }
    return RouteProgress(offRouteMetres: best, remainingMetres: remaining, index: bestIndex);
  }

  /// Distance (metres) from point P to segment AB and the position t along AB.
  static (double, double) _project(LatLng a, LatLng b, double lat, double lon) {
    // Local equirectangular projection, accurate enough for a few kilometres.
    final k = math.cos(lat * math.pi / 180);
    double x(double lo) => lo * k * 111320;
    double y(double la) => la * 110540;
    final ax = x(a.longitude), ay = y(a.latitude);
    final bx = x(b.longitude), by = y(b.latitude);
    final px = x(lon), py = y(lat);
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    var t = len2 == 0 ? 0.0 : ((px - ax) * dx + (py - ay) * dy) / len2;
    t = t.clamp(0.0, 1.0);
    final cx = ax + t * dx, cy = ay + t * dy;
    final d = math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
    return (d, t);
  }
}
