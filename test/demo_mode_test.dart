import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/l10n/strings.dart';
import 'package:mlinzi_sos/models/models.dart';

SosAlert alert({required bool simulated, AlertStatus status = AlertStatus.sent}) => SosAlert(
      id: 'demo1',
      createdAt: DateTime(2026, 11, 30, 17, 0),
      message: 'SOS test',
      status: status,
      location: LocationStatus.available,
      simulated: simulated,
    );

void main() {
  group('demonstration mode is always labelled', () {
    test('a demo alert is never shown as a plain "Sent"', () {
      for (final lang in AppLang.values) {
        final t = S(lang);
        final label = t.alertLabel(alert(simulated: true), endedByUser: false);
        expect(label, startsWith('${t.demoTag} · '));
      }
    });
    test('a real alert keeps its plain label', () {
      final t = S(AppLang.en);
      expect(t.alertLabel(alert(simulated: false), endedByUser: false), isNot(contains('Demo')));
    });
    test('demo wording says no real SMS was sent', () {
      expect(S(AppLang.en).demoNote, contains('No real SMS was sent'));
      expect(S(AppLang.fr).demoNote, contains('Aucun vrai SMS'));
      expect(S(AppLang.en).demoChannel, contains('no real SMS'));
      expect(S(AppLang.en).countdownDemo(1), contains('No real SMS will be sent'));
    });
  });
}
