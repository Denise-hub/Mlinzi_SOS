import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/l10n/strings.dart';
import 'package:mlinzi_sos/models/models.dart';
import 'package:mlinzi_sos/services/sos_queue.dart';
import 'package:mlinzi_sos/services/alert_text.dart';

GatewayDelivery row({String? reason, required DateTime updated, GatewayState state = GatewayState.queued, bool retryable = true}) =>
    GatewayDelivery(
      alertId: 'a1',
      contactId: 'c1',
      contactName: 'Nicole',
      phone: '+33600000102',
      state: state,
      reason: reason,
      retryable: retryable,
      updatedAt: updated,
    );

void main() {
  const en = S(AppLang.en);
  const fr = S(AppLang.fr);
  final now = DateTime(2026, 11, 28, 14, 0);

  group('retry pace while the server is not deployed', () {
    test('a not-deployed row waits 15 minutes between tries', () {
      final r = row(reason: 'gateway_not_deployed', updated: now.subtract(const Duration(minutes: 1)));
      expect(SosQueue.waitingForDeploy(r, now), isTrue);
      final later = row(reason: 'gateway_not_deployed', updated: now.subtract(const Duration(minutes: 15)));
      expect(SosQueue.waitingForDeploy(later, now), isFalse);
    });
    test('other reasons keep their normal pace', () {
      expect(SosQueue.waitingForDeploy(row(reason: 'no_internet', updated: now), now), isFalse);
      expect(SosQueue.waitingForDeploy(row(updated: now), now), isFalse);
    });
  });

  group('honest follow-up wording', () {
    test('nothing sent on the emulator with the server not deployed', () {
      final r = FollowUpResult(
        kind: 'location', seq: 1, at: now, gateway: 0, sim: 0, notSent: 2,
        reason: 'gateway_not_deployed', emulator: true,
      );
      final text = en.followUpEvent(r);
      expect(text, startsWith('Location update #1: not sent to 2'));
      expect(text, contains('messaging service not available yet'));
      expect(text, contains('test device: no SMS from this phone'));
      expect(text.toLowerCase(), isNot(contains('accepted')));
      expect(text.toLowerCase(), isNot(contains('handed')));
    });
    test('counts each route separately and never calls a hand-over a delivery', () {
      final r = FollowUpResult(kind: 'safe', seq: 0, at: now, gateway: 1, sim: 1, notSent: 0);
      final text = en.followUpEvent(r);
      expect(text, contains('sent through the Mlinzi SMS service to 1'));
      expect(text, contains('SMS from this phone on its way to 1'));
      expect(text.toLowerCase(), isNot(contains('delivered')));
      expect(fr.followUpEvent(r), startsWith('Message « en sécurité » : '));
    });
    test('a saved-only alert says no SMS left the phone', () {
      final note = en.waitingNote(reason: 'gateway_not_deployed', gateway: true, emulator: true);
      expect(note, startsWith('Your alert has not been sent yet.'));
      expect(note, contains('every 15 min'));
      expect(note.toLowerCase(), isNot(contains('handing')));
      expect(en.alertMessageTitle, 'Alert message');
    });
    test('follow-up result survives a restart', () {
      final r = FollowUpResult(kind: 'location', seq: 3, at: now, gateway: 2, sim: 0, notSent: 0, reason: null);
      final back = FollowUpResult.fromMap(r.toMap())!;
      expect([back.kind, back.seq, back.gateway, back.notSent, back.at], ['location', 3, 2, 0, now]);
    });
  });

  group('ending an alert', () {
    test('a contact nothing reached is stopped, not failed', () {
      final g = row(reason: 'ended_by_user', updated: now, state: GatewayState.failed, retryable: false);
      expect(contactAlertState(gateway: g, simCanRetry: false), ContactAlertState.stopped);
      expect(en.contactStateLabel(ContactAlertState.stopped), 'STOPPED – NOT SENT');
    });
    test('a real gateway failure stays failed', () {
      final g = row(reason: 'invalid_phone_number', updated: now, state: GatewayState.failed, retryable: false);
      expect(contactAlertState(gateway: g, simCanRetry: false), ContactAlertState.failed);
    });
  });

  group('overdue journey through the gateway', () {
    final journey = JourneyRecord(
      id: 'j1',
      destination: 'Westlands',
      startedAt: DateTime(2026, 11, 28, 18, 0),
      expectedArrival: DateTime(2026, 11, 28, 18, 40),
    );
    SosAlert alert(String type) => SosAlert(
          id: 'overdue-j1',
          createdAt: now,
          message: 'x',
          status: AlertStatus.pending,
          location: LocationStatus.available,
          simulated: false,
          journeyId: 'j1',
          alertType: type,
        );
    test('the server text says where and when, not the generic SOS line', () {
      expect(SosQueue.distressFor(alert('journey_overdue'), journey, 'Je suis en danger', french: true),
          'trajet vers Westlands non confirmé (arrivée prévue 18:40)');
      expect(SosQueue.distressFor(alert('journey_overdue'), journey, 'Help', french: false),
          'has not confirmed arrival at Westlands (expected 18:40)');
      expect(SosQueue.distressFor(alert('sos'), journey, 'Je suis en danger', french: true), 'Je suis en danger');
    });
    test('a long destination is cut so the alert stays one SMS', () {
      final r = overdueReason(destination: 'Jomo Kenyatta International Airport Terminal 1A', expectedArrival: journey.expectedArrival);
      expect(r.length, lessThanOrEqualTo(80));
    });
  });
}

