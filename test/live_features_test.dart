import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mlinzi_sos/services/alert_text.dart';
import 'package:mlinzi_sos/services/phone_format.dart';
import 'package:mlinzi_sos/services/route_estimate.dart';

void main() {
  group('international phone numbers', () {
    test('the country list covers the world', () {
      expect(DialCountry.all.length, greaterThan(200));
      expect(DialCountry.byIso('FR').dial, '33');
      expect(DialCountry.byIso('CD').dial, '243');
      expect(DialCountry.byIso('BR').flag, '🇧🇷');
    });

    test('national numbers become E.164 for their country', () {
      expect(toE164(DialCountry.byIso('FR'), '06 12 34 56 78'), '+33612345678');
      expect(toE164(DialCountry.byIso('US'), '(201) 555-0123'), '+12015550123');
      expect(toE164(DialCountry.byIso('CD'), '0991234567'), '+243991234567');
      expect(toE164(DialCountry.byIso('GB'), '07400 123456'), '+447400123456');
    });

    test('a pasted international number keeps its own country', () {
      expect(toE164(DialCountry.byIso('KE'), '+33 6 12 34 56 78'), '+33612345678');
      expect(toE164(DialCountry.byIso('KE'), '0033612345678'), '+33612345678');
    });

    test('wrong lengths are refused', () {
      expect(toE164(DialCountry.byIso('FR'), '0612'), isNull);
      expect(toE164(DialCountry.byIso('KE'), '0712 345 67'), isNull);
    });

    test('+1 resolves to the United States, not a smaller region', () {
      expect(readPhone('+12015550123').country.iso, 'US');
      expect(readPhone('+447400123456').country.iso, 'GB');
    });
  });

  group('live route', () {
    const body = '{"code":"Ok","routes":[{"distance":2000.0,"duration":300.0,'
        '"geometry":{"type":"LineString","coordinates":[[36.80,-1.30],[36.81,-1.30],[36.82,-1.30]]}}]}';

    test('OSRM geometry is parsed as latitude/longitude', () {
      final route = RouteEstimate.parse(body)!;
      expect(route.metres, 2000);
      expect(route.seconds, 300);
      expect(route.points.length, 3);
      expect(route.points.first.latitude, closeTo(-1.30, 1e-9));
      expect(route.points.first.longitude, closeTo(36.80, 1e-9));
    });

    test('progress shrinks as the traveller moves along the road', () {
      final route = [const LatLng(-1.30, 36.80), const LatLng(-1.30, 36.81), const LatLng(-1.30, 36.82)];
      final atStart = RouteProgress.of(route, -1.30, 36.80)!;
      final halfway = RouteProgress.of(route, -1.30, 36.81)!;
      expect(atStart.remainingMetres, greaterThan(halfway.remainingMetres));
      expect(halfway.remainingMetres, closeTo(1113, 25));
      expect(halfway.offRouteMetres, lessThan(1));
    });

    test('leaving the road is measured', () {
      final route = [const LatLng(-1.30, 36.80), const LatLng(-1.30, 36.82)];
      final off = RouteProgress.of(route, -1.302, 36.81)!;
      expect(off.offRouteMetres, closeTo(221, 10));
    });
  });

  group('emergency messages', () {
    test('a location update carries a fresh map link and its number', () {
      final text = locationUpdateMessage(
        name: 'Amina',
        at: DateTime(2026, 11, 12, 18, 40),
        latitude: 48.8584,
        longitude: 2.2945,
        accuracy: 12,
        sequence: 3,
      );
      // Short, GSM-7-safe link: no "https://", 5 decimals, "+/-" accuracy.
      expect(text, contains('maps.google.com/?q=48.85840,2.29450'));
      expect(text, contains('3'));
      expect(text, contains('+/-12m'));
    });

    test('the all-clear message names the person', () {
      expect(safeMessage(name: 'Amina', at: DateTime(2026, 11, 12, 19), french: false), contains('Amina reported being safe'));
    });
  });
}
