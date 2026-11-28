enum AlertStatus { pending, sent, failed, acknowledged, cancelled, composed }

enum LocationStatus { available, denied, unavailable }

enum JourneyStatus { active, dueSoon, safetyCheck, overdue, escalated, arrived }

enum DeliveryState { pending, submitted, failed, delivered, unknown, opened }

enum AppLang { fr, en }

enum SavedPlaceKind { none, chosen, gps }

class TrustedContact {
  const TrustedContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
  });

  final String id;
  final String name;
  final String phone;
  final String relation;

  TrustedContact copyWith({
    String? name,
    String? phone,
    String? relation,
  }) {
    return TrustedContact(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relation: relation ?? this.relation,
    );
  }
}

class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.alertId,
    required this.label,
    required this.at,
  });

  final String id;
  final String alertId;
  final String label;
  final DateTime at;
}

class SosAlert {
  const SosAlert({
    required this.id,
    required this.createdAt,
    required this.message,
    required this.status,
    required this.location,
    required this.simulated,
    this.cancelled = false,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.journeyId,
    this.alertType = 'sos',
  });

  final String id;
  final DateTime createdAt;
  final String message;
  final AlertStatus status;
  final LocationStatus location;
  final bool simulated;
  final bool cancelled;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final String? journeyId;
  final String alertType;

  SosAlert copyWith({AlertStatus? status, bool? cancelled, String? message}) {
    return SosAlert(
      id: id,
      createdAt: createdAt,
      message: message ?? this.message,
      status: status ?? this.status,
      location: location,
      simulated: simulated,
      cancelled: cancelled ?? this.cancelled,
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      journeyId: journeyId,
      alertType: alertType,
    );
  }
}

class AlertDelivery {
  const AlertDelivery({
    required this.id,
    required this.alertId,
    required this.contactId,
    required this.contactName,
    required this.phone,
    required this.sendStatus,
    required this.deliveryStatus,
    required this.updatedAt,
    this.error,
  });

  final String id;
  final String alertId;
  final String contactId;
  final String contactName;
  final String phone;
  final DeliveryState sendStatus;
  final DeliveryState deliveryStatus;
  final DateTime updatedAt;
  final String? error;

  AlertDelivery copyWith({
    DeliveryState? sendStatus,
    DeliveryState? deliveryStatus,
    String? error,
    DateTime? updatedAt,
  }) {
    return AlertDelivery(
      id: id,
      alertId: alertId,
      contactId: contactId,
      contactName: contactName,
      phone: phone,
      sendStatus: sendStatus ?? this.sendStatus,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      error: error ?? this.error,
    );
  }
}

class JourneyRecord {
  const JourneyRecord({
    required this.id,
    required this.destination,
    required this.startedAt,
    required this.expectedArrival,
    this.destinationLat,
    this.destinationLon,
    this.arrivedAt,
    this.alertPreview = false,
    this.startLabel = '',
    this.startLat,
    this.startLon,
    this.purpose = '',
    this.expectedDistanceM,
    this.distanceSource = 'manual',
    this.travelledM = 0,
    this.expectedDurationMin = 0,
    this.phase = 'active',
    this.contactIds = const [],
  });

  final String id;
  final String destination;
  final DateTime startedAt;
  final DateTime expectedArrival;
  final double? destinationLat;
  final double? destinationLon;
  final DateTime? arrivedAt;
  final bool alertPreview;
  final String startLabel;
  final double? startLat;
  final double? startLon;
  final String purpose;
  final double? expectedDistanceM;
  final String distanceSource;
  final double travelledM;
  final int expectedDurationMin;
  final String phase;
  final List<String> contactIds;

  JourneyStatus statusAt(DateTime now) {
    if (arrivedAt != null || phase == 'completed') return JourneyStatus.arrived;
    if (phase == 'escalated' || alertPreview) return JourneyStatus.escalated;
    if (phase == 'safety') return JourneyStatus.safetyCheck;
    if (!now.isBefore(expectedArrival)) return JourneyStatus.overdue;
    if (expectedArrival.difference(now) <= const Duration(minutes: 5)) {
      return JourneyStatus.dueSoon;
    }
    return JourneyStatus.active;
  }

  JourneyRecord copyWith({
    DateTime? arrivedAt,
    bool? alertPreview,
    double? travelledM,
    String? phase,
    double? startLat,
    double? startLon,
    String? startLabel,
    DateTime? expectedArrival,
    double? expectedDistanceM,
    String? distanceSource,
  }) {
    return JourneyRecord(
      id: id,
      destination: destination,
      startedAt: startedAt,
      expectedArrival: expectedArrival ?? this.expectedArrival,
      destinationLat: destinationLat,
      destinationLon: destinationLon,
      arrivedAt: arrivedAt ?? this.arrivedAt,
      alertPreview: alertPreview ?? this.alertPreview,
      startLabel: startLabel ?? this.startLabel,
      startLat: startLat ?? this.startLat,
      startLon: startLon ?? this.startLon,
      purpose: purpose,
      expectedDistanceM: expectedDistanceM ?? this.expectedDistanceM,
      distanceSource: distanceSource ?? this.distanceSource,
      travelledM: travelledM ?? this.travelledM,
      expectedDurationMin: expectedDurationMin,
      phase: phase ?? this.phase,
      contactIds: contactIds,
    );
  }
}

/// Internet gateway (Africa's Talking via the Mlinzi server) state for one
/// contact of one alert. `submitted` = the gateway accepted the SMS;
/// only a delivery report makes it `delivered`.
enum GatewayState { queued, sending, submitted, delivered, failed }

/// What really happened to one follow-up message (a live position update or
/// the all-clear), per route. Nothing here is a delivery receipt: [gateway]
/// counts contacts Africa's Talking accepted, [sim] counts SMS the phone
/// handed to Android, [notSent] the contacts reached by neither.
class FollowUpResult {
  const FollowUpResult({
    required this.kind,
    required this.seq,
    required this.at,
    required this.gateway,
    required this.sim,
    required this.notSent,
    this.reason,
    this.emulator = false,
    this.composerOpened = false,
  });

  final String kind; // 'location' | 'safe'
  final int seq;
  final DateTime at;
  final int gateway;
  final int sim;
  final int notSent;
  final String? reason;
  final bool emulator;
  final bool composerOpened;

  Map<String, Object?> toMap() => {
        'kind': kind,
        'seq': seq,
        'at': at.millisecondsSinceEpoch,
        'gateway': gateway,
        'sim': sim,
        'notSent': notSent,
        'reason': reason,
        'emulator': emulator,
        'composer': composerOpened,
      };

  static FollowUpResult? fromMap(Object? raw) {
    if (raw is! Map || raw['at'] is! int) return null;
    return FollowUpResult(
      kind: '${raw['kind'] ?? 'location'}',
      seq: (raw['seq'] as num?)?.toInt() ?? 0,
      at: DateTime.fromMillisecondsSinceEpoch(raw['at'] as int),
      gateway: (raw['gateway'] as num?)?.toInt() ?? 0,
      sim: (raw['sim'] as num?)?.toInt() ?? 0,
      notSent: (raw['notSent'] as num?)?.toInt() ?? 0,
      reason: raw['reason'] as String?,
      emulator: raw['emulator'] == true,
      composerOpened: raw['composer'] == true,
    );
  }
}

class GatewayDelivery {
  const GatewayDelivery({
    required this.alertId,
    required this.contactId,
    required this.contactName,
    required this.phone,
    required this.state,
    required this.updatedAt,
    this.reason,
    this.retryable = true,
    this.attempts = 0,
  });

  final String alertId;
  final String contactId;
  final String contactName;
  final String phone;
  final GatewayState state;
  final String? reason;
  final bool retryable;
  final int attempts;
  final DateTime updatedAt;

  bool get open =>
      state == GatewayState.queued ||
      state == GatewayState.sending ||
      (state == GatewayState.failed && retryable);

  GatewayDelivery copyWith({
    GatewayState? state,
    String? reason,
    bool clearReason = false,
    bool? retryable,
    int? attempts,
    DateTime? updatedAt,
  }) {
    return GatewayDelivery(
      alertId: alertId,
      contactId: contactId,
      contactName: contactName,
      phone: phone,
      state: state ?? this.state,
      reason: clearReason ? null : (reason ?? this.reason),
      retryable: retryable ?? this.retryable,
      attempts: attempts ?? this.attempts,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// What the user sees per contact, across every channel (honest wording).
/// [stopped]: the user ended the alert before anything left for this contact.
enum ContactAlertState { saved, queued, submitted, delivered, failed, stopped }

/// Best state across the SIM SMS row and the gateway row for one contact.
/// Delivered only with a receipt; submitted only once a network or gateway
/// accepted the message; queued while any channel can still try.
ContactAlertState contactAlertState({AlertDelivery? sim, GatewayDelivery? gateway, required bool simCanRetry}) {
  final simDelivered = sim?.deliveryStatus == DeliveryState.delivered;
  if (simDelivered || gateway?.state == GatewayState.delivered) return ContactAlertState.delivered;
  if (sim?.sendStatus == DeliveryState.submitted || gateway?.state == GatewayState.submitted) {
    return ContactAlertState.submitted;
  }
  final simOpen = sim != null &&
      (sim.sendStatus == DeliveryState.pending || (sim.sendStatus == DeliveryState.failed && simCanRetry));
  if (simOpen || (gateway?.open ?? false)) return ContactAlertState.queued;
  if (sim == null && gateway == null) return ContactAlertState.saved;
  final simTried = sim != null && sim.sendStatus != DeliveryState.failed;
  if (!simTried && (gateway?.reason == 'ended_by_user' || gateway?.reason == 'cancelled')) {
    return ContactAlertState.stopped;
  }
  return ContactAlertState.failed;
}
