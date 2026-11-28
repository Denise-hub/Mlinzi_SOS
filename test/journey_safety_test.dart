import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/models/models.dart';
import 'package:mlinzi_sos/services/app_prefs.dart';
import 'package:mlinzi_sos/state/mock_session.dart';

JourneyRecord _journey({String phase = 'active', bool alerted = false}) {
  final now = DateTime.now();
  return JourneyRecord(
    id: 'j1',
    destination: 'Westlands, Nairobi',
    startedAt: now.subtract(const Duration(minutes: 20)),
    expectedArrival: now.subtract(const Duration(minutes: 5)),
    phase: phase,
    alertPreview: alerted,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => AppPrefs.resetForTest());

  test('an escalated journey stays open until the user says they are safe', () {
    final session = MockSession()..signedIn = true;
    session.journeys = [_journey(phase: 'escalated', alerted: true)];
    expect(session.activeJourney?.id, 'j1');
  });

  test('a completed journey is no longer open', () {
    final session = MockSession()..signedIn = true;
    session.journeys = [_journey(phase: 'completed')];
    expect(session.activeJourney, isNull);
  });

  test('I am safe closes an escalated journey', () async {
    final session = MockSession()..signedIn = true;
    session.journeys = [_journey(phase: 'escalated', alerted: true)];
    await session.confirmArrival('j1').timeout(const Duration(seconds: 20));
    expect(session.journeys.first.phase, 'completed');
    expect(session.journeys.first.arrivedAt, isNotNull);
    expect(session.activeJourney, isNull);
  });

  test('a new journey cannot start while an escalated one is unresolved', () async {
    final session = MockSession()..signedIn = true;
    session.journeys = [_journey(phase: 'escalated', alerted: true)];
    final now = DateTime.now();
    final next = JourneyRecord(
      id: 'j2',
      destination: 'Kilimani',
      startedAt: now,
      expectedArrival: now.add(const Duration(minutes: 30)),
    );
    final error = await session.startJourney(next, consented: true);
    expect(error, session.t.journeyAlreadyActive);
  });
}
