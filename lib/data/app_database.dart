import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';

/// SQLite blobs come back as [Uint8List] or as a plain byte list.
Uint8List? avatarBytesFromSql(Object? value) {
  if (value == null) return null;
  if (value is Uint8List) return value.isEmpty ? null : value;
  if (value is List) {
    final bytes = Uint8List.fromList(value.cast<int>());
    return bytes.isEmpty ? null : bytes;
  }
  return null;
}

class StoredProfile {
  const StoredProfile({
    required this.fullName,
    required this.email,
    required this.lang,
    required this.distressMessage,
    required this.signedIn,
    required this.deviceOnly,
    this.passwordHash,
    this.passwordSalt,
    this.firebaseUid,
    this.placeName = '',
    this.savedLat,
    this.savedLon,
    this.savedKind = 'none',
    this.avatar,
  });

  final String fullName;
  final String email;
  final String lang;
  final String distressMessage;
  final bool signedIn;
  final bool deviceOnly;
  final String? passwordHash;
  final String? passwordSalt;
  final String? firebaseUid;
  final String placeName;
  final double? savedLat;
  final double? savedLon;
  final String savedKind;
  final Uint8List? avatar;

  bool matchesPassword(String password) {
    final salt = passwordSalt;
    final hash = passwordHash;
    if (salt == null || hash == null || salt.isEmpty || hash.isEmpty) return false;
    return hashPassword(salt, password) == hash;
  }
}

class StoredSettings {
  const StoredSettings({
    this.graceMinutes = 10,
    this.destinationRadiusM = 150,
    this.escalationEnabled = true,
  });

  final int graceMinutes;
  final int destinationRadiusM;
  final bool escalationEnabled;
}

String hashPassword(String salt, String password) =>
    sha256.convert(utf8.encode('$salt::$password')).toString();

String newSalt() => const Uuid().v4();

/// Local store. [AppDatabase.memory] keeps rows in process memory so widget
/// tests never open SQLite. The Android app uses [AppDatabase.open].
class AppDatabase {
  AppDatabase.memory() : _memory = true;

  AppDatabase._(this._db) : _memory = false;

  final bool _memory;
  Database? _db;

  StoredProfile? _profile;
  StoredSettings _settings = const StoredSettings();
  final List<TrustedContact> _contacts = [];
  final List<SosAlert> _alerts = [];
  final List<AlertDelivery> _deliveries = [];
  final List<GatewayDelivery> _gateway = [];
  final List<JourneyRecord> _journeys = [];
  final List<AuditEvent> _audit = [];
  final List<Map<String, Object?>> _queue = [];
  final List<Map<String, Object?>> _points = [];

  static Future<AppDatabase> open() async {
    final db = await openDatabase(
      'mlinzi_sos.db',
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        // v2 (27 Nov 2026): internet-gateway state per contact. Additive only.
        if (oldVersion < 2) await _createGatewayTable(db);
      },
      onCreate: (db, version) async {
        await _createGatewayTable(db);
        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            full_name TEXT NOT NULL,
            email TEXT NOT NULL,
            lang TEXT NOT NULL,
            distress_message TEXT NOT NULL,
            signed_in INTEGER NOT NULL,
            device_only INTEGER NOT NULL,
            password_hash TEXT,
            password_salt TEXT,
            firebase_uid TEXT,
            place_name TEXT NOT NULL,
            saved_lat REAL,
            saved_lon REAL,
            saved_kind TEXT NOT NULL,
            avatar BLOB
          )''');
        await db.execute('''
          CREATE TABLE trusted_contacts (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            phone TEXT NOT NULL,
            relation TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE alerts (
            id TEXT PRIMARY KEY,
            alert_type TEXT NOT NULL,
            message TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            lat REAL,
            lon REAL,
            accuracy REAL,
            location_status TEXT NOT NULL,
            status TEXT NOT NULL,
            journey_id TEXT,
            cancelled INTEGER NOT NULL,
            simulated INTEGER NOT NULL
          )''');
        await db.execute('CREATE INDEX idx_alerts_created ON alerts(created_at)');
        await db.execute('''
          CREATE TABLE alert_deliveries (
            id TEXT PRIMARY KEY,
            alert_id TEXT NOT NULL,
            contact_id TEXT NOT NULL,
            contact_name TEXT NOT NULL,
            phone TEXT NOT NULL,
            send_status TEXT NOT NULL,
            delivery_status TEXT NOT NULL,
            error TEXT,
            updated_at INTEGER NOT NULL,
            UNIQUE(alert_id, contact_id)
          )''');
        await db.execute('''
          CREATE TABLE journeys (
            id TEXT PRIMARY KEY,
            destination TEXT NOT NULL,
            destination_lat REAL,
            destination_lon REAL,
            start_label TEXT NOT NULL,
            start_lat REAL,
            start_lon REAL,
            purpose TEXT NOT NULL,
            expected_distance_m REAL,
            distance_source TEXT NOT NULL,
            travelled_m REAL NOT NULL,
            expected_duration_min INTEGER NOT NULL,
            started_at INTEGER NOT NULL,
            expected_arrival INTEGER NOT NULL,
            arrived_at INTEGER,
            phase TEXT NOT NULL,
            alert_sent INTEGER NOT NULL,
            contact_ids TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE journey_locations (
            id TEXT PRIMARY KEY,
            journey_id TEXT NOT NULL,
            lat REAL NOT NULL,
            lon REAL NOT NULL,
            accuracy REAL NOT NULL,
            recorded_distance_m REAL NOT NULL,
            recorded_at INTEGER NOT NULL
          )''');
        await db.execute('CREATE INDEX idx_points_journey ON journey_locations(journey_id, recorded_at)');
        await db.execute('''
          CREATE TABLE safety_checkins (
            id TEXT PRIMARY KEY,
            journey_id TEXT NOT NULL,
            scheduled_at INTEGER NOT NULL,
            response TEXT,
            responded_at INTEGER,
            escalation_status TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE audit_events (
            id TEXT PRIMARY KEY,
            alert_id TEXT NOT NULL,
            label TEXT NOT NULL,
            at INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE app_settings (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            grace_minutes INTEGER NOT NULL,
            destination_radius_m INTEGER NOT NULL,
            escalation_enabled INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE sync_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            entity TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            UNIQUE(entity, entity_id)
          )''');
        await db.insert('app_settings', {
          'id': 1,
          'grace_minutes': 10,
          'destination_radius_m': 150,
          'escalation_enabled': 1,
        });
      },
    );
    return AppDatabase._(db);
  }

  Future<StoredProfile?> loadProfile() async {
    if (_memory) return _profile;
    final rows = await _db!.query('profile', where: 'id = 1');
    if (rows.isEmpty) return null;
    return _profileFrom(rows.first);
  }

  Future<void> saveProfile(StoredProfile profile) async {
    if (_memory) {
      _profile = profile;
      return;
    }
    await _db!.insert('profile', _profileTo(profile), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> setSignedIn(bool value) async {
    if (_memory) {
      final current = _profile;
      if (current != null) {
        _profile = StoredProfile(
          fullName: current.fullName,
          email: current.email,
          lang: current.lang,
          distressMessage: current.distressMessage,
          signedIn: value,
          deviceOnly: current.deviceOnly,
          passwordHash: current.passwordHash,
          passwordSalt: current.passwordSalt,
          firebaseUid: current.firebaseUid,
          placeName: current.placeName,
          savedLat: current.savedLat,
          savedLon: current.savedLon,
          savedKind: current.savedKind,
          avatar: current.avatar,
        );
      }
      return;
    }
    await _db!.update('profile', {'signed_in': value ? 1 : 0}, where: 'id = 1');
  }

  Future<void> clearPersonalData() async {
    if (_memory) {
      _profile = null;
      _contacts.clear();
      _alerts.clear();
      _deliveries.clear();
      _gateway.clear();
      _journeys.clear();
      _audit.clear();
      _queue.clear();
      return;
    }
    final db = _db!;
    await db.delete('profile');
    await db.delete('trusted_contacts');
    await db.delete('alerts');
    await db.delete('alert_deliveries');
    await db.delete('gateway_deliveries');
    await db.delete('journeys');
    await db.delete('journey_locations');
    await db.delete('safety_checkins');
    await db.delete('audit_events');
    await db.delete('sync_queue');
  }

  Future<List<TrustedContact>> loadContacts() async {
    if (_memory) return List.of(_contacts);
    final rows = await _db!.query('trusted_contacts', orderBy: 'name');
    return rows
        .map(
          (row) => TrustedContact(
            id: row['id']! as String,
            name: row['name']! as String,
            phone: row['phone']! as String,
            relation: row['relation']! as String,
          ),
        )
        .toList();
  }

  Future<void> saveContact(TrustedContact contact) async {
    if (_memory) {
      _contacts.removeWhere((item) => item.id == contact.id);
      _contacts.add(contact);
      return;
    }
    await _db!.insert(
      'trusted_contacts',
      {
        'id': contact.id,
        'name': contact.name,
        'phone': contact.phone,
        'relation': contact.relation,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteContact(String id) async {
    if (_memory) {
      _contacts.removeWhere((item) => item.id == id);
      return;
    }
    await _db!.delete('trusted_contacts', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SosAlert>> loadAlerts() async {
    if (_memory) return List.of(_alerts);
    final rows = await _db!.query('alerts', orderBy: 'created_at DESC');
    return rows.map(_alertFrom).toList();
  }

  Future<void> saveAlert(SosAlert alert) async {
    if (_memory) {
      _alerts.removeWhere((item) => item.id == alert.id);
      _alerts.insert(0, alert);
      return;
    }
    await _db!.insert(
      'alerts',
      {
        'id': alert.id,
        'alert_type': alert.alertType,
        'message': alert.message,
        'created_at': alert.createdAt.millisecondsSinceEpoch,
        'lat': alert.latitude,
        'lon': alert.longitude,
        'accuracy': alert.accuracy,
        'location_status': alert.location.name,
        'status': alert.status.name,
        'journey_id': alert.journeyId,
        'cancelled': alert.cancelled ? 1 : 0,
        'simulated': alert.simulated ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<void> _createGatewayTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS gateway_deliveries (
        alert_id TEXT NOT NULL,
        contact_id TEXT NOT NULL,
        contact_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        state TEXT NOT NULL,
        reason TEXT,
        retryable INTEGER NOT NULL,
        attempts INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (alert_id, contact_id)
      )''');
  }

  Future<List<GatewayDelivery>> loadGatewayDeliveries() async {
    if (_memory) return List.of(_gateway);
    final rows = await _db!.query('gateway_deliveries', orderBy: 'updated_at DESC');
    return rows
        .map((row) => GatewayDelivery(
              alertId: row['alert_id']! as String,
              contactId: row['contact_id']! as String,
              contactName: row['contact_name']! as String,
              phone: row['phone']! as String,
              state: GatewayState.values.asNameMap()[row['state']] ?? GatewayState.failed,
              reason: row['reason'] as String?,
              retryable: (row['retryable'] as int? ?? 1) == 1,
              attempts: row['attempts'] as int? ?? 0,
              updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
            ))
        .toList();
  }

  Future<void> saveGatewayDelivery(GatewayDelivery item) async {
    if (_memory) {
      _gateway.removeWhere((g) => g.alertId == item.alertId && g.contactId == item.contactId);
      _gateway.insert(0, item);
      return;
    }
    await _db!.insert(
      'gateway_deliveries',
      {
        'alert_id': item.alertId,
        'contact_id': item.contactId,
        'contact_name': item.contactName,
        'phone': item.phone,
        'state': item.state.name,
        'reason': item.reason,
        'retryable': item.retryable ? 1 : 0,
        'attempts': item.attempts,
        'updated_at': item.updatedAt.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AlertDelivery>> loadDeliveries() async {
    if (_memory) return List.of(_deliveries);
    final rows = await _db!.query('alert_deliveries', orderBy: 'updated_at DESC');
    return rows.map(_deliveryFrom).toList();
  }

  Future<AlertDelivery?> deliveryFor(String alertId, String contactId) async {
    final all = await loadDeliveries();
    for (final item in all) {
      if (item.alertId == alertId && item.contactId == contactId) return item;
    }
    return null;
  }

  Future<void> saveDelivery(AlertDelivery delivery) async {
    if (_memory) {
      _deliveries.removeWhere((item) => item.id == delivery.id);
      _deliveries.insert(0, delivery);
      return;
    }
    await _db!.insert(
      'alert_deliveries',
      {
        'id': delivery.id,
        'alert_id': delivery.alertId,
        'contact_id': delivery.contactId,
        'contact_name': delivery.contactName,
        'phone': delivery.phone,
        'send_status': delivery.sendStatus.name,
        'delivery_status': delivery.deliveryStatus.name,
        'error': delivery.error,
        'updated_at': delivery.updatedAt.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<JourneyRecord>> loadJourneys() async {
    if (_memory) return List.of(_journeys);
    final rows = await _db!.query('journeys', orderBy: 'started_at DESC');
    return rows.map(_journeyFrom).toList();
  }

  Future<void> saveJourney(JourneyRecord journey) async {
    if (_memory) {
      _journeys.removeWhere((item) => item.id == journey.id);
      _journeys.insert(0, journey);
      return;
    }
    await _db!.insert(
      'journeys',
      {
        'id': journey.id,
        'destination': journey.destination,
        'destination_lat': journey.destinationLat,
        'destination_lon': journey.destinationLon,
        'start_label': journey.startLabel,
        'start_lat': journey.startLat,
        'start_lon': journey.startLon,
        'purpose': journey.purpose,
        'expected_distance_m': journey.expectedDistanceM,
        'distance_source': journey.distanceSource,
        'travelled_m': journey.travelledM,
        'expected_duration_min': journey.expectedDurationMin,
        'started_at': journey.startedAt.millisecondsSinceEpoch,
        'expected_arrival': journey.expectedArrival.millisecondsSinceEpoch,
        'arrived_at': journey.arrivedAt?.millisecondsSinceEpoch,
        'phase': journey.phase,
        'alert_sent': journey.alertPreview ? 1 : 0,
        'contact_ids': jsonEncode(journey.contactIds),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> savePoint({
    required String id,
    required String journeyId,
    required double latitude,
    required double longitude,
    required double accuracy,
    required double travelledM,
    required DateTime at,
  }) async {
    final row = {
      'id': id,
      'journey_id': journeyId,
      'lat': latitude,
      'lon': longitude,
      'accuracy': accuracy,
      'recorded_distance_m': travelledM,
      'recorded_at': at.millisecondsSinceEpoch,
    };
    if (_memory) {
      _points.add(row);
      return;
    }
    await _db!.insert('journey_locations', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Recorded positions for a journey (or an emergency, keyed by alert id), oldest first.
  Future<List<Map<String, Object?>>> loadPoints(String ownerId) async {
    if (_memory) {
      return _points.where((row) => row['journey_id'] == ownerId).toList();
    }
    return _db!.query(
      'journey_locations',
      where: 'journey_id = ?',
      whereArgs: [ownerId],
      orderBy: 'recorded_at ASC',
    );
  }

  /// Deletes every stored position. Journeys and alerts keep their summary.
  Future<int> clearLocationHistory() async {
    if (_memory) {
      final count = _points.length;
      _points.clear();
      return count;
    }
    return _db!.delete('journey_locations');
  }

  Future<void> saveCheckin({
    required String id,
    required String journeyId,
    required DateTime scheduledAt,
    String? response,
    DateTime? respondedAt,
    required String escalationStatus,
  }) async {
    if (_memory) return;
    await _db!.insert(
      'safety_checkins',
      {
        'id': id,
        'journey_id': journeyId,
        'scheduled_at': scheduledAt.millisecondsSinceEpoch,
        'response': response,
        'responded_at': respondedAt?.millisecondsSinceEpoch,
        'escalation_status': escalationStatus,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AuditEvent>> loadAudit() async {
    if (_memory) return List.of(_audit);
    final rows = await _db!.query('audit_events', orderBy: 'at DESC');
    return rows
        .map(
          (row) => AuditEvent(
            id: row['id']! as String,
            alertId: row['alert_id']! as String,
            label: row['label']! as String,
            at: DateTime.fromMillisecondsSinceEpoch(row['at']! as int),
          ),
        )
        .toList();
  }

  Future<void> saveAudit(AuditEvent event) async {
    if (_memory) {
      _audit.removeWhere((item) => item.id == event.id);
      _audit.insert(0, event);
      return;
    }
    await _db!.insert('audit_events', {
      'id': event.id,
      'alert_id': event.alertId,
      'label': event.label,
      'at': event.at.millisecondsSinceEpoch,
    });
  }

  Future<StoredSettings> loadSettings() async {
    if (_memory) return _settings;
    final rows = await _db!.query('app_settings', where: 'id = 1');
    if (rows.isEmpty) return const StoredSettings();
    final row = rows.first;
    return StoredSettings(
      graceMinutes: row['grace_minutes']! as int,
      destinationRadiusM: row['destination_radius_m']! as int,
      escalationEnabled: (row['escalation_enabled']! as int) == 1,
    );
  }

  Future<void> saveSettings(StoredSettings settings) async {
    if (_memory) {
      _settings = settings;
      return;
    }
    await _db!.insert(
      'app_settings',
      {
        'id': 1,
        'grace_minutes': settings.graceMinutes,
        'destination_radius_m': settings.destinationRadiusM,
        'escalation_enabled': settings.escalationEnabled ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> enqueue(String entity, String id) async {
    if (_memory) {
      _queue.removeWhere((item) => item['entity'] == entity && item['entity_id'] == id);
      _queue.add({'entity': entity, 'entity_id': id});
      return;
    }
    await _db!.insert(
      'sync_queue',
      {'entity': entity, 'entity_id': id},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<Map<String, Object?>>> pendingSync() async {
    if (_memory) return List.of(_queue);
    return _db!.query('sync_queue', orderBy: 'id');
  }

  Future<void> completeSync(String entity, String id) async {
    if (_memory) {
      _queue.removeWhere((item) => item['entity'] == entity && item['entity_id'] == id);
      return;
    }
    await _db!.delete(
      'sync_queue',
      where: 'entity = ? AND entity_id = ?',
      whereArgs: [entity, id],
    );
  }

  StoredProfile _profileFrom(Map<String, Object?> row) {
    final avatar = row['avatar'];
    return StoredProfile(
      fullName: row['full_name']! as String,
      email: row['email']! as String,
      lang: row['lang']! as String,
      distressMessage: row['distress_message']! as String,
      signedIn: (row['signed_in']! as int) == 1,
      deviceOnly: (row['device_only']! as int) == 1,
      passwordHash: row['password_hash'] as String?,
      passwordSalt: row['password_salt'] as String?,
      firebaseUid: row['firebase_uid'] as String?,
      placeName: row['place_name']! as String,
      savedLat: (row['saved_lat'] as num?)?.toDouble(),
      savedLon: (row['saved_lon'] as num?)?.toDouble(),
      savedKind: row['saved_kind']! as String,
      avatar: avatarBytesFromSql(avatar),
    );
  }

  Map<String, Object?> _profileTo(StoredProfile profile) => {
        'id': 1,
        'full_name': profile.fullName,
        'email': profile.email,
        'lang': profile.lang,
        'distress_message': profile.distressMessage,
        'signed_in': profile.signedIn ? 1 : 0,
        'device_only': profile.deviceOnly ? 1 : 0,
        'password_hash': profile.passwordHash,
        'password_salt': profile.passwordSalt,
        'firebase_uid': profile.firebaseUid,
        'place_name': profile.placeName,
        'saved_lat': profile.savedLat,
        'saved_lon': profile.savedLon,
        'saved_kind': profile.savedKind,
        'avatar': profile.avatar,
      };

  SosAlert _alertFrom(Map<String, Object?> row) => SosAlert(
        id: row['id']! as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
        message: row['message']! as String,
        status: AlertStatus.values.byName(row['status']! as String),
        location: LocationStatus.values.byName(row['location_status']! as String),
        simulated: (row['simulated']! as int) == 1,
        cancelled: (row['cancelled']! as int) == 1,
        latitude: row['lat'] as double?,
        longitude: row['lon'] as double?,
        accuracy: (row['accuracy'] as num?)?.toDouble(),
        journeyId: row['journey_id'] as String?,
        alertType: row['alert_type']! as String,
      );

  AlertDelivery _deliveryFrom(Map<String, Object?> row) => AlertDelivery(
        id: row['id']! as String,
        alertId: row['alert_id']! as String,
        contactId: row['contact_id']! as String,
        contactName: row['contact_name']! as String,
        phone: row['phone']! as String,
        sendStatus: DeliveryState.values.byName(row['send_status']! as String),
        deliveryStatus: DeliveryState.values.byName(row['delivery_status']! as String),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
        error: row['error'] as String?,
      );

  JourneyRecord _journeyFrom(Map<String, Object?> row) => JourneyRecord(
        id: row['id']! as String,
        destination: row['destination']! as String,
        destinationLat: (row['destination_lat'] as num?)?.toDouble(),
        destinationLon: (row['destination_lon'] as num?)?.toDouble(),
        startedAt: DateTime.fromMillisecondsSinceEpoch(row['started_at']! as int),
        expectedArrival: DateTime.fromMillisecondsSinceEpoch(row['expected_arrival']! as int),
        arrivedAt: row['arrived_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(row['arrived_at']! as int),
        alertPreview: (row['alert_sent']! as int) == 1,
        startLabel: row['start_label']! as String,
        startLat: (row['start_lat'] as num?)?.toDouble(),
        startLon: (row['start_lon'] as num?)?.toDouble(),
        purpose: row['purpose']! as String,
        expectedDistanceM: (row['expected_distance_m'] as num?)?.toDouble(),
        distanceSource: row['distance_source']! as String,
        travelledM: (row['travelled_m'] as num?)?.toDouble() ?? 0,
        expectedDurationMin: row['expected_duration_min']! as int,
        phase: row['phase']! as String,
        contactIds: _ids(row['contact_ids'] as String?),
      );

  List<String> _ids(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((item) => item.toString()).toList();
    } catch (_) {}
    return const [];
  }
}
