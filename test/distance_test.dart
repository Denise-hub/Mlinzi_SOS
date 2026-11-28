import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/services/alert_text.dart';
import 'package:mlinzi_sos/services/distance_track.dart';

void main() {
  test('distance ignores a GPS jump and a straight-line shortcut', () {
    final track = DistanceTrack();
    final start = DateTime(2026, 11, 8, 15);
    expect(
      track.add(latitude: -1.67, longitude: 29.22, accuracy: 8, at: start),
      0,
    );
    final step = track.add(
      latitude: -1.671,
      longitude: 29.221,
      accuracy: 8,
      at: start.add(const Duration(seconds: 20)),
    );
    expect(step, greaterThan(10));
    final before = track.metres;
    final jump = track.add(
      latitude: -1.4,
      longitude: 29.22,
      accuracy: 8,
      at: start.add(const Duration(seconds: 25)),
    );
    expect(jump, 0);
    expect(track.metres, before);
  });

  test('remaining distance is the expected total minus travelled', () {
    expect(estimatedRemainingMetres(expectedMetres: 12000, travelledMetres: 3500), 8500);
    expect(estimatedRemainingMetres(expectedMetres: 1000, travelledMetres: 4000), 0);
    expect(estimatedRemainingMetres(expectedMetres: null, travelledMetres: 10), isNull);
  });

  test('arrival time is departure plus the typed duration', () {
    final departure = DateTime(2026, 11, 8, 15);
    final arrival = departure.add(const Duration(minutes: 35));
    expect(arrival, DateTime(2026, 11, 8, 15, 35));
  });

  test('SOS text keeps the name, time and map link', () {
    final text = sosMessage(
      name: 'Denise',
      distress: 'Je suis en danger.',
      at: DateTime(2026, 11, 8, 15, 5),
      latitude: -1.67,
      longitude: 29.22,
      french: true,
    );
    expect(text, contains('Denise'));
    expect(text, contains('15:05'));
    expect(text, contains('maps.google.com/?q=-1.67000,29.22000'));
  });
}
