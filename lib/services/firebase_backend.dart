import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/models.dart';
import 'device_bridge.dart';

/// Firebase Auth + Firestore. Disabled until `google-services.json` is present.
/// Local SOS and journey tracking never wait on this class.
class FirebaseBackend {
  FirebaseBackend._();

  static bool enabled = false;
  static String? lastError;

  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static Future<void>? _starting;

  /// Safe to call more than once: every caller waits for the same start-up.
  /// main() starts it before the preferences and database load, in parallel.
  /// If start-up failed, the next call (for example a sign-in tap) tries again.
  static Future<void> initialize() {
    if (!enabled && _starting != null && lastError != null) _starting = null;
    return _starting ??= _initialize();
  }

  static Future<void> _initialize() async {
    final clock = Stopwatch()..start();
    // Firebase.initializeApp() itself is the real test: it succeeds when
    // google-services.json was built in and throws cleanly when it was not.
    // The platform-channel check is only a hint now: on a slow start it can
    // time out, and a timeout must not switch Firebase off.
    bool? configured;
    try {
      configured = await DeviceBridge.firebaseConfigured();
    } catch (_) {
      configured = null;
    }
    try {
      await Firebase.initializeApp();
      enabled = true;
      lastError = null;
    } catch (error) {
      enabled = false;
      lastError = configured == false ? 'google-services.json missing ($error)' : error.toString();
    }
    debugPrint('MlinziAuth Firebase init: enabled=$enabled configCheck=$configured '
        '${clock.elapsedMilliseconds} ms${lastError == null ? '' : ' error=$lastError'}');
  }

  static User? get user => enabled ? _auth.currentUser : null;

  static bool get emailVerified => enabled && (_auth.currentUser?.emailVerified ?? false);

  static Stream<User?> get authChanges =>
      enabled ? _auth.authStateChanges() : const Stream<User?>.empty();

  static Future<String?> signIn(String email, String password) async {
    if (!enabled) await initialize(); // start-up may have failed: try once more
    if (!enabled) return 'firebase_unavailable';
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (error) {
      return error.code;
    }
  }

  static Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!enabled) await initialize(); // start-up may have failed: try once more
    if (!enabled) return 'firebase_unavailable';
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await cred.user?.updateDisplayName(name);
      await _userDoc(cred.user!.uid).set({
        'fullName': name,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return null;
    } on FirebaseAuthException catch (error) {
      return error.code;
    }
  }

  static Future<String?> sendEmailVerification() async {
    if (!enabled || _auth.currentUser == null) return null;
    try {
      await _auth.currentUser!.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (error) {
      return error.code;
    }
  }

  static Future<String?> resetPassword(String email) async {
    if (!enabled) await initialize(); // start-up may have failed: try once more
    if (!enabled) return 'firebase_unavailable';
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (error) {
      return error.code;
    }
  }

  static Future<void> signOut() async {
    if (!enabled) return;
    await _auth.signOut();
  }

  static DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  static CollectionReference<Map<String, dynamic>> _col(String name) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('No Firebase user');
    }
    return _userDoc(uid).collection(name);
  }

  static Future<bool> saveProfile({
    required String fullName,
    required String distressMessage,
    required String lang,
  }) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _userDoc(_auth.currentUser!.uid).set({
        'fullName': fullName,
        'email': _auth.currentUser!.email,
        'distressMessage': distressMessage,
        'lang': lang,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveSettings({
    required int graceMinutes,
    required int destinationRadiusM,
    required bool escalationEnabled,
  }) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('settings').doc('prefs').set({
        'graceMinutes': graceMinutes,
        'destinationRadiusM': destinationRadiusM,
        'escalationEnabled': escalationEnabled,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveContact(TrustedContact contact) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('trustedContacts').doc(contact.id).set({
        'name': contact.name,
        'phone': contact.phone,
        'relation': contact.relation,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> removeContact(String id) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('trustedContacts').doc(id).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveAlert(SosAlert alert) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('alerts').doc(alert.id).set({
        'alertType': alert.alertType,
        'createdAt': Timestamp.fromDate(alert.createdAt),
        'message': alert.message,
        'status': alert.status.name,
        'location': alert.location.name,
        'lat': alert.latitude,
        'lon': alert.longitude,
        'accuracy': alert.accuracy,
        'journeyId': alert.journeyId,
        'cancelled': alert.cancelled,
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveDelivery(AlertDelivery delivery) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('alerts').doc(delivery.alertId).collection('deliveries').doc(delivery.id).set({
        'contactId': delivery.contactId,
        'contactName': delivery.contactName,
        'phone': delivery.phone,
        'sendStatus': delivery.sendStatus.name,
        'deliveryStatus': delivery.deliveryStatus.name,
        'error': delivery.error,
        'updatedAt': Timestamp.fromDate(delivery.updatedAt),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveJourney(JourneyRecord journey) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('journeys').doc(journey.id).set({
        'destination': journey.destination,
        'destinationLat': journey.destinationLat,
        'destinationLon': journey.destinationLon,
        'startLabel': journey.startLabel,
        'startLat': journey.startLat,
        'startLon': journey.startLon,
        'purpose': journey.purpose,
        'expectedDistanceM': journey.expectedDistanceM,
        'distanceSource': journey.distanceSource,
        'travelledM': journey.travelledM,
        'expectedDurationMin': journey.expectedDurationMin,
        'startedAt': Timestamp.fromDate(journey.startedAt),
        'expectedArrival': Timestamp.fromDate(journey.expectedArrival),
        'arrivedAt': journey.arrivedAt == null ? null : Timestamp.fromDate(journey.arrivedAt!),
        'phase': journey.phase,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// One thinned location sample. Continuous tracks stay on the phone.
  static Future<bool> saveJourneyPoint({
    required String journeyId,
    required String pointId,
    required double latitude,
    required double longitude,
    required double accuracy,
    required double travelledM,
    required DateTime at,
  }) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('journeys').doc(journeyId).collection('locations').doc(pointId).set({
        'lat': latitude,
        'lon': longitude,
        'accuracy': accuracy,
        'travelledM': travelledM,
        'at': Timestamp.fromDate(at),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Live position during an active emergency, so a cloud copy follows the alert.
  static Future<bool> saveAlertPoint({
    required String alertId,
    required String pointId,
    required double latitude,
    required double longitude,
    required double accuracy,
    required DateTime at,
  }) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      final alert = _col('alerts').doc(alertId);
      await alert.collection('locations').doc(pointId).set({
        'lat': latitude,
        'lon': longitude,
        'accuracy': accuracy,
        'at': Timestamp.fromDate(at),
      });
      await alert.set({
        'lastLat': latitude,
        'lastLon': longitude,
        'lastAt': Timestamp.fromDate(at),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveCheckin({
    required String journeyId,
    required String checkinId,
    required DateTime scheduledAt,
    String? response,
    DateTime? respondedAt,
    required String escalationStatus,
  }) async {
    if (!enabled || _auth.currentUser == null) return false;
    try {
      await _col('journeys').doc(journeyId).collection('checkins').doc(checkinId).set({
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'response': response,
        'respondedAt': respondedAt == null ? null : Timestamp.fromDate(respondedAt),
        'escalationStatus': escalationStatus,
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveAudit(AuditEvent event) async {
    if (!enabled || _auth.currentUser == null) return;
    try {
      await _col('audit').doc(event.id).set({
        'alertId': event.alertId,
        'label': event.label,
        'at': Timestamp.fromDate(event.at),
      });
    } catch (_) {}
  }
}
