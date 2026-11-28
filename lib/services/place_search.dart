import 'dart:convert';

import 'package:http/http.dart' as http;

class PlaceHit {
  const PlaceHit({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final double latitude;
  final double longitude;

  /// First two parts of the full address, e.g. "Westlands, Nairobi".
  String get shortLabel {
    final parts = label.split(',').map((part) => part.trim()).where((part) => part.isNotEmpty).toList();
    if (parts.length <= 2) return label;
    return '${parts[0]}, ${parts[1]}';
  }
}

class PlaceSearch {
  static const _agent = 'MlinziSOS/1.0 (com.mlinzi.mlinzi_sos)';

  /// Worldwide search (OpenStreetMap Nominatim). Results near [nearLat]/[nearLon]
  /// are preferred but places in any country are returned.
  ///
  /// The public Nominatim server allows about one request per second and no
  /// heavy use; a production build should use its own geocoder or a paid API.
  static Future<List<PlaceHit>> query(
    String text, {
    required String language,
    double? nearLat,
    double? nearLon,
  }) async {
    final trimmed = text.trim();
    if (trimmed.length < 3) return const [];
    final params = {
      'q': trimmed,
      'format': 'jsonv2',
      'limit': '6',
      'addressdetails': '0',
    };
    if (nearLat != null && nearLon != null) {
      // A soft bias box of roughly ±1° around the user; not a restriction.
      params['viewbox'] = '${nearLon - 1},${nearLat + 1},${nearLon + 1},${nearLat - 1}';
    }
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', params);
    final response = await http.get(uri, headers: {
      'User-Agent': _agent,
      'Accept-Language': language,
    }).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw StateError('search ${response.statusCode}');
    }
    final data = jsonDecode(response.body);
    if (data is! List) return const [];
    final hits = <PlaceHit>[];
    for (final item in data) {
      if (item is! Map) continue;
      final lat = double.tryParse('${item['lat']}');
      final lon = double.tryParse('${item['lon']}');
      final label = '${item['display_name'] ?? ''}'.trim();
      if (lat == null || lon == null || label.isEmpty) continue;
      hits.add(PlaceHit(label: label, latitude: lat, longitude: lon));
    }
    return hits;
  }

  static Future<String?> reverse(
    double latitude,
    double longitude, {
    required String language,
  }) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': '$latitude',
      'lon': '$longitude',
      'format': 'jsonv2',
    });
    final response = await http.get(uri, headers: {
      'User-Agent': _agent,
      'Accept-Language': language,
    }).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body);
    if (data is! Map) return null;
    final label = '${data['display_name'] ?? ''}'.trim();
    return label.isEmpty ? null : label;
  }
}
