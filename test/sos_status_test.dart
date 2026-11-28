import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/data/app_database.dart';
import 'package:mlinzi_sos/models/models.dart';
import 'package:mlinzi_sos/services/app_prefs.dart';
import 'package:mlinzi_sos/services/sos_queue.dart';

AlertDelivery sim(DeliveryState send, {DeliveryState delivery = DeliveryState.unknown, String? error}) => AlertDelivery(
      id: 'd1',
      alertId: 'a1',
      contactId: 'c1',
      contactName: 'Amani',
      phone: '+254700000001',
      sendStatus: send,
      deliveryStatus: delivery,
      updatedAt: DateTime(2026, 11, 27),
      error: error,
    );

GatewayDelivery gw(GatewayState state, {bool retryable = true}) => GatewayDelivery(
      alertId: 'a1',
      contactId: 'c1',
      contactName: 'Amani',
      phone: '+254700000001',
      state: state,
      retryable: retryable,
      updatedAt: DateTime(2026, 11, 27),
    );

void main() {
  group('honest per-contact state', () {
    test('nothing attempted yet is only locally saved', () {
      expect(contactAlertState(simCanRetry: true), ContactAlertState.saved);
    });
    test('handed to Android is queued, not submitted', () {
      expect(contactAlertState(sim: sim(DeliveryState.pending), simCanRetry: true), ContactAlertState.queued);
    });
    test('network acceptance is submitted, a receipt is delivered', () {
      expect(contactAlertState(sim: sim(DeliveryState.submitted), simCanRetry: true), ContactAlertState.submitted);
      expect(
        contactAlertState(sim: sim(DeliveryState.submitted, delivery: DeliveryState.delivered), simCanRetry: true),
        ContactAlertState.delivered,
      );
      expect(contactAlertState(gateway: gw(GatewayState.delivered), simCanRetry: false), ContactAlertState.delivered);
    });
    test('SIM failed without credit but gateway queued is still queued', () {
      expect(
        contactAlertState(sim: sim(DeliveryState.failed, error: 'result_1'), gateway: gw(GatewayState.queued), simCanRetry: false),
        ContactAlertState.queued,
      );
    });
    test('failed only when no channel can try again', () {
      expect(
        contactAlertState(sim: sim(DeliveryState.failed, error: 'permission'), gateway: gw(GatewayState.failed, retryable: false), simCanRetry: false),
        ContactAlertState.failed,
      );
      expect(contactAlertState(sim: sim(DeliveryState.failed, error: 'result_1'), simCanRetry: true), ContactAlertState.queued);
    });
    test('gateway submitted wins over a failed SIM', () {
      expect(
        contactAlertState(sim: sim(DeliveryState.failed, error: 'result_1'), gateway: gw(GatewayState.submitted), simCanRetry: true),
        ContactAlertState.submitted,
      );
    });
  });

  group('queue storage', () {
    test('gateway rows round-trip and replace by alert + contact', () async {
      final db = AppDatabase.memory();
      await db.saveGatewayDelivery(gw(GatewayState.queued));
      await db.saveGatewayDelivery(gw(GatewayState.submitted));
      final rows = await db.loadGatewayDeliveries();
      expect(rows, hasLength(1));
      expect(rows.single.state, GatewayState.submitted);
    });

    test('an ended alert is never retried', () async {
      AppPrefs.resetForTest();
      expect(SosQueue.isEnded('a1'), isFalse);
      await SosQueue.markEnded('a1');
      expect(SosQueue.isEnded('a1'), isTrue);
      final alert = SosAlert(
        id: 'a1',
        createdAt: DateTime.now(),
        message: 'SOS',
        status: AlertStatus.pending,
        location: LocationStatus.unavailable,
        simulated: false,
      );
      expect(SosQueue.alertOpen(alert, SosQueue.simWindow, DateTime.now()), isFalse);
    });

    test('SIM errors worth retrying', () {
      expect(SosQueue.simRetryable('result_1'), isTrue);
      expect(SosQueue.simRetryable('no_confirmation'), isTrue);
      expect(SosQueue.simRetryable('permission'), isFalse);
    });

    test('gateway is off unless the build enables it, so nothing is queued', () async {
      final db = AppDatabase.memory();
      final alert = SosAlert(
        id: 'a2',
        createdAt: DateTime.now(),
        message: 'SOS',
        status: AlertStatus.pending,
        location: LocationStatus.unavailable,
        simulated: false,
      );
      await SosQueue(db).queueGateway(alert, const [TrustedContact(id: 'c1', name: 'A', phone: '+254700000001', relation: 'x')]);
      expect(await db.loadGatewayDeliveries(), isEmpty);
      expect(await SosQueue(db).runGateway(), isFalse);
    });
  });
}
