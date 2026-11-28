enum AlertStatus { pending, sent, failed, acknowledged, cancelled }

enum LocationStatus { available, denied, unavailable }

enum AppLang { fr, en }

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
  });

  final String id;
  final DateTime createdAt;
  final String message;
  final AlertStatus status;
  final LocationStatus location;
  final bool simulated;
  final bool cancelled;

  SosAlert copyWith({AlertStatus? status, bool? cancelled}) {
    return SosAlert(
      id: id,
      createdAt: createdAt,
      message: message,
      status: status ?? this.status,
      location: location,
      simulated: simulated,
      cancelled: cancelled ?? this.cancelled,
    );
  }
}
