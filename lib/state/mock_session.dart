import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/alert_text.dart';
import '../services/country_channels.dart';
import '../services/app_prefs.dart';
import '../services/device_bridge.dart';
import '../services/distance_track.dart';
import '../services/firebase_backend.dart';
import '../services/journey_monitor.dart';
import '../services/route_estimate.dart';
import '../services/safety_permissions.dart';
import '../services/sos_gateway.dart';
import '../services/sos_queue.dart';

class MockSession extends ChangeNotifier {
  MockSession({AppDatabase? database}) : db = database ?? AppDatabase.memory() {
    _monitor = JourneyMonitor(onFix: _onFix, onTick: _onTick);
  }

  final AppDatabase db;
  final _uuid = const Uuid();
  late final JourneyMonitor _monitor;
  StreamSubscription<List<ConnectivityResult>>? _linkSub;
  StreamSubscription<dynamic>? _authSub;
  DateTime _lastUi = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastCloudPoint = DateTime.fromMillisecondsSinceEpoch(0);
  String? _salt;
  String? _hash;
  double? _accuracy;
  final Set<String> _sending = {};

  AppLang lang = AppLang.fr;
  bool signedIn = false;
  bool ready = false;
  bool online = false;
  bool deviceOnly = true;
  bool trackingEnabled = false;
  String fullName = const S(AppLang.fr).guestName;
  String email = '';
  String? firebaseUid;
  String placeName = '';
  double? savedLat;
  double? savedLon;
  SavedPlaceKind savedKind = SavedPlaceKind.none;
  Uint8List? avatarBytes;
  LocationStatus location = LocationStatus.unavailable;
  bool gpsChecked = false;
  double? deviceLat;
  double? deviceLon;
  List<JourneyRecord> journeys = [];
  String distressMessage = const S(AppLang.fr).defaultMessage;
  List<TrustedContact> contacts = [];
  List<SosAlert> alerts = [];
  List<AlertDelivery> deliveries = [];

  /// True on the Android emulator (simulated SIM and network).
  bool onEmulator = false;

  /// Demonstration mode (test devices only): an SOS walks through the whole
  /// flow with clearly labelled demo statuses and never contacts the gateway,
  /// Africa's Talking or the SIM.
  bool demoMode = false;
  bool get demoActive => demoMode && onEmulator;

  Future<void> setDemoMode(bool value) async {
    demoMode = value;
    notifyListeners();
    await AppPrefs.set('demoMode', value);
  }

  /// Internet-gateway state per contact (empty unless the build enables it).
  List<GatewayDelivery> gatewayRows = [];

  late final SosQueue _queue = SosQueue(db);
  List<AuditEvent> audit = [];
  int graceMinutes = 10;
  int destinationRadiusM = 150;
  bool escalationEnabled = true;

  /// Light, Dark or follow the phone. Saved in [AppPrefs].
  ThemeMode themeMode = ThemeMode.system;

  // ---- Live emergency -----------------------------------------------------
  /// How often a moving phone sends a fresh map link during an emergency.
  static const shareEvery = Duration(minutes: 5);

  /// A still phone confirms its position at this slower pace.
  static const shareIdle = Duration(minutes: 15);

  /// Live sharing stops on its own after this long, to protect battery and
  /// the contacts' inboxes. The user can start a new SOS at any time.
  static const shareLimit = Duration(hours: 2);

  String? emergencyAlertId;
  DateTime? emergencyStartedAt;
  DateTime? lastShareAt;
  int shareCount = 0;

  /// Result of the last live position update (null: none attempted yet).
  FollowUpResult? lastShare;
  double? _sharedLat;
  double? _sharedLon;
  DateTime _lastCloudAlertPoint = DateTime.fromMillisecondsSinceEpoch(0);
  bool _sharing = false;

  bool get emergencyActive => emergencyAlertId != null;

  // ---- Live journey --------------------------------------------------------
  RouteEstimate? route;
  RouteProgress? routeProgress;
  bool routing = false;
  DateTime _routeAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _routeJourney;
  double? heading;
  double? speedMps;
  final Map<String, List<LatLng>> _trails = {};

  /// Positions recorded for a journey or an emergency, oldest first.
  List<LatLng> trailFor(String id) => _trails[id] ?? const [];

  /// Estimated arrival from the live route and the traveller's position.
  DateTime? get liveEta {
    final progress = routeProgress;
    final current = route;
    if (progress == null || current == null || current.speed <= 0) return null;
    final moving = speedMps != null && speedMps! > 1.2 ? speedMps! : current.speed;
    final pace = (moving + current.speed) / 2;
    return DateTime.now().add(Duration(seconds: (progress.remainingMetres / pace).round()));
  }

  S get t => S(lang);
  bool get usingFirebase => FirebaseBackend.enabled;

  /// The journey that is not resolved yet: travelling, at the safety check, or
  /// escalated (contacts alerted, waiting for the user to say they are safe).
  JourneyRecord? get activeJourney {
    for (final journey in journeys) {
      if (journey.phase == 'active' || journey.phase == 'safety' || journey.phase == 'escalated') {
        return journey;
      }
    }
    return null;
  }

  List<GatewayDelivery> gatewayFor(String alertId) =>
      gatewayRows.where((item) => item.alertId == alertId).toList();

  /// Can the SIM channel of this row still be tried again (free while it fails)?
  bool simCanRetry(AlertDelivery item) =>
      !SosQueue.isEnded(item.alertId) &&
      SosQueue.simRetryable(item.error) &&
      (_sendAttempts[item.id] ?? 1) < SosQueue.maxSimAttempts &&
      DateTime.now().difference(
            alerts.where((a) => a.id == item.alertId).firstOrNull?.createdAt ?? DateTime.now(),
          ) <=
          SosQueue.simWindow;

  List<AlertDelivery> deliveriesFor(String alertId) =>
      deliveries.where((item) => item.alertId == alertId).toList();

  Future<void> bootstrap() async {
    final clock = Stopwatch()..start();
    void stage(String name) => debugPrint('boot: $name ${clock.elapsedMilliseconds} ms');
    await FirebaseBackend.initialize();
    stage('firebase');
    final settings = await db.loadSettings();
    graceMinutes = settings.graceMinutes.clamp(2, 120);
    destinationRadiusM = settings.destinationRadiusM.clamp(50, 500);
    escalationEnabled = settings.escalationEnabled;
    final profile = await db.loadProfile();
    final user = FirebaseBackend.user;
    if (user != null) {
      await _restoreFirebaseUser(profile, user.uid, user.email ?? '', user.displayName);
    } else {
      signedIn = false;
      if (profile != null && profile.signedIn) {
        await db.setSignedIn(false);
      }
    }
    stage('profile');
    _authSub ??= FirebaseBackend.authChanges.listen((next) {
      if (!ready || next != null || !signedIn) return;
      signedIn = false;
      unawaited(db.setSignedIn(false));
      notifyListeners();
    });
    trackingEnabled = true;
    ready = true;
    await refreshLink();
    stage('link');
    _linkSub ??= Connectivity().onConnectivityChanged.listen((_) {
      unawaited(refreshLink().then((_) => notifyListeners()));
      // A network change often means the radio is back: retry what is queued.
      unawaited(_resumeQueue());
    });
    await _importNative();
    stage('native');
    final prefs = await AppPrefs.load();
    themeMode = savedThemeMode(prefs);
    _restoreEmergency(prefs['emergency']);
    _restoreAttempts(prefs['smsAttempts']);
    unawaited(DeviceBridge.isEmulator().then((value) {
      onEmulator = value;
      notifyListeners();
    }));
    unawaited(DeviceBridge.simInfo().then((sim) {
      simCountry = sim.country;
      notifyListeners();
    }));
    // Messages that were queued or failed before the app was closed resume now.
    unawaited(_resumeQueue());
    final active = activeJourney;
    if (active != null) {
      await _loadTrail(active.id);
      await _refreshPlan(active, reschedule: true);
    }
    stage('journey');
    if (signedIn) await _syncTracking();
    stage('tracking');
    unawaited(_flush());
    notifyListeners();
    if (signedIn) unawaited(refreshGpsQuietly());
  }

  Future<void> onResume() async {
    if (!ready) return;
    await refreshLink();
    // The background worker may have sent or recorded receipts while closed.
    await AppPrefs.reload();
    _restoreAttempts(AppPrefs.get('smsAttempts'));
    demoMode = AppPrefs.get('demoMode') == true;
    alerts = await db.loadAlerts();
    deliveries = await db.loadDeliveries();
    gatewayRows = await db.loadGatewayDeliveries();
    await _applyReceipts();
    await _importNative();
    await _syncTracking();
    unawaited(_flush());
    notifyListeners();
    if (signedIn) unawaited(refreshGpsQuietly());
  }

  /// Reads one position when permission is already granted, so Home shows a
  /// real GPS state and an SOS starts from a recent fix. Never shows a
  /// permission prompt; the user is asked only when they start an SOS or journey.
  Future<void> refreshGpsQuietly() async {
    if (_monitor.running) return; // the live stream is already updating it
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
        if (permission == LocationPermission.deniedForever) {
          gpsChecked = true;
          location = LocationStatus.denied;
          notifyListeners();
        }
        return;
      }
      await _readFix();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshLink() async {
    try {
      final results = await Connectivity().checkConnectivity();
      online = results.any(
        (item) =>
            item == ConnectivityResult.wifi ||
            item == ConnectivityResult.mobile ||
            item == ConnectivityResult.ethernet ||
            item == ConnectivityResult.vpn,
      );
    } catch (_) {
      online = false;
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (themeMode == mode) return;
    themeMode = mode;
    unawaited(AppPrefs.set('themeMode', mode.name));
    notifyListeners();
  }

  /// Reads the saved theme before the first frame of the signed-in UI.
  static ThemeMode savedThemeMode(Map<String, Object?> prefs) {
    final raw = prefs['themeMode'];
    return ThemeMode.values.where((mode) => mode.name == raw).firstOrNull ?? ThemeMode.system;
  }

  void setLang(AppLang value) {
    final previous = t;
    lang = value;
    if (distressMessage == previous.defaultMessage) distressMessage = t.defaultMessage;
    if (fullName == previous.guestName) fullName = t.guestName;
    unawaited(_persistProfile());
    notifyListeners();
  }

  Future<String?> signIn({required String email, required String password}) async {
    if (!_validEmail(email) || password.length < 6) return t.mockError;
    if (!usingFirebase) return t.authUnavailable;
    if (!await _internet()) return t.signInNeedsInternet;
    final typed = email.trim();
    final error = await FirebaseBackend.signIn(typed, password);
    if (error != null) return _authMessage(error);
    final profile = await db.loadProfile();
    await _restoreFirebaseUser(
      profile,
      FirebaseBackend.user?.uid ?? '',
      typed,
      FirebaseBackend.user?.displayName,
    );
    notifyListeners();
    unawaited(_flush());
    return null;
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String confirm,
  }) async {
    if (name.trim().isEmpty || !_validEmail(email) || password.length < 6 || password != confirm) {
      return t.mockError;
    }
    if (!usingFirebase) return t.authUnavailable;
    if (!await _internet()) return t.registerNeedsInternet;
    final error = await FirebaseBackend.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
    );
    if (error != null) return _authMessage(error);
    unawaited(FirebaseBackend.sendEmailVerification());
    final existing = await db.loadProfile();
    final typed = email.trim();
    final same = existing != null && existing.email.toLowerCase() == typed.toLowerCase();
    if (existing != null && !same) {
      await db.clearPersonalData();
      _clearLists();
    } else if (same) {
      _applyProfile(existing);
      await _reloadLists();
    }
    fullName = name.trim();
    this.email = typed;
    firebaseUid = FirebaseBackend.user?.uid;
    deviceOnly = false;
    _salt = null;
    _hash = null;
    signedIn = true;
    notifyListeners();
    await _persistProfile();
    unawaited(_flush());
    return null;
  }

  Future<String?> resetPassword(String email) async {
    if (!_validEmail(email)) return t.invalidEmail;
    if (!usingFirebase) return t.authUnavailable;
    if (!await _internet()) return t.signInNeedsInternet;
    final error = await FirebaseBackend.resetPassword(email);
    if (error == null || error == 'user-not-found') return null;
    return _authMessage(error);
  }

  Future<void> signOut() async {
    await _clearEmergency();
    await _monitor.stop();
    if (ready) {
      await DeviceBridge.cancelSafety();
      await DeviceBridge.clearSafetyPlan();
      await FirebaseBackend.signOut();
    }
    signedIn = false;
    await db.setSignedIn(false);
    notifyListeners();
  }

  String? saveContact(TrustedContact contact) {
    final phone = contact.phone.trim();
    if (!validPhone(phone)) return t.phoneInvalid;
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final duplicate = contacts.any(
      (item) => item.id != contact.id && item.phone.replaceAll(RegExp(r'\D'), '') == digits,
    );
    if (duplicate) return t.duplicatePhone;
    contact = contact.copyWith(phone: phone.startsWith('+') ? phone : '+$digits');
    final isNew = !contacts.any((item) => item.id == contact.id);
    if (isNew && contacts.length >= 3) return t.maxContacts;
    contacts = [...contacts.where((item) => item.id != contact.id), contact];
    unawaited(db.saveContact(contact));
    unawaited(_afterCloud('contact', contact.id, () => FirebaseBackend.saveContact(contact)));
    notifyListeners();
    return null;
  }

  void removeContact(String id) {
    contacts = contacts.where((item) => item.id != id).toList();
    unawaited(db.deleteContact(id));
    unawaited(_afterCloud('contact', id, () => FirebaseBackend.removeContact(id)));
    notifyListeners();
  }

  /// Starts reading GPS the moment the SOS button is pressed, so the alert
  /// does not wait for a fix after the countdown.
  Future<void> warmUpLocation() async {
    final fresh = _lastFixAt != null &&
        DateTime.now().difference(_lastFixAt!) < const Duration(seconds: 45) &&
        deviceLat != null;
    if (fresh || _warming != null) return;
    _warming = _readFix(precise: true).whenComplete(() => _warming = null);
  }

  Future<void>? _warming;
  DateTime? _lastFixAt;

  /// SOS: capture the best location available within a few seconds, save the
  /// alert, send one SMS per trusted contact through the cellular network, then
  /// keep sharing the position until the user ends the emergency.
  ///
  /// Works with or without a journey and without internet. If SMS cannot be
  /// sent directly (permission refused, no SIM), the phone's SMS app is opened
  /// with every contact and the text filled in, and the status says so.
  Future<SosAlert> activateSos({String? journeyId}) async {
    // Recorded on the phone first, before any wait for GPS or network.
    final alertId = _uuid.v4();
    await _recordEarly(alertId, journeyId);
    final warming = _warming;
    if (warming != null) {
      await warming.timeout(const Duration(seconds: 6), onTimeout: () {});
    } else {
      await _readFix(precise: true).timeout(const Duration(seconds: 8), onTimeout: () {});
    }
    final journey = _journey(journeyId);
    final body = sosMessage(
      name: fullName,
      distress: distressMessage,
      at: DateTime.now(),
      latitude: deviceLat,
      longitude: deviceLon,
      accuracy: _accuracy,
      destination: journey?.destination,
      expectedArrival: journey?.expectedArrival,
      french: lang == AppLang.fr,
    );
    final alert = await _dispatch(
      alertId: alertId,
      body: body,
      journeyId: journeyId,
      alertType: journeyId == null ? 'sos' : 'journey_sos',
      composerFallback: true,
      targets: _targets(journey),
    );
    if (alert.status != AlertStatus.cancelled) {
      await _beginEmergency(alert);
    }
    return alert;
  }

  /// Writes the SOS to SQLite at once with the location known so far, so it
  /// exists even if the phone dies during the GPS wait. Dispatch updates it.
  Future<void> _recordEarly(String alertId, String? journeyId) async {
    final journey = _journey(journeyId);
    final early = SosAlert(
      id: alertId,
      createdAt: DateTime.now(),
      message: sosMessage(
        name: fullName,
        distress: distressMessage,
        at: DateTime.now(),
        latitude: deviceLat,
        longitude: deviceLon,
        accuracy: _accuracy,
        destination: journey?.destination,
        expectedArrival: journey?.expectedArrival,
        french: lang == AppLang.fr,
      ),
      status: AlertStatus.pending,
      location: location,
      simulated: false,
      latitude: deviceLat,
      longitude: deviceLon,
      accuracy: _accuracy,
      journeyId: journeyId,
      alertType: journeyId == null ? 'sos' : 'journey_sos',
    );
    alerts = [early, ...alerts.where((item) => item.id != alertId)];
    await db.saveAlert(early);
    _audit(alertId, t.savedOnPhoneEvent);
    notifyListeners();
  }

  /// Re-sends to every contact whose message did not leave the phone.
  Future<SosAlert?> retryAlert(String alertId) async {
    final alert = alerts.where((item) => item.id == alertId).firstOrNull;
    if (alert == null) return null;
    final failed = deliveriesFor(alertId)
        .where((item) => item.sendStatus == DeliveryState.failed || item.sendStatus == DeliveryState.opened)
        .map((item) => item.contactId)
        .toSet();
    final targets = failed.isEmpty
        ? contacts
        : contacts.where((item) => failed.contains(item.id)).toList();
    return _dispatch(
      alertId: alertId,
      body: alert.message,
      journeyId: alert.journeyId,
      alertType: alert.alertType,
      composerFallback: true,
      targets: targets,
      force: true,
    );
  }

  /// True while something for this alert may still be sent later (a queued
  /// gateway row or a SIM retry) and the user has not ended it.
  bool alertStillOpen(String alertId) {
    final alert = alerts.where((a) => a.id == alertId).firstOrNull;
    if (alert == null || SosQueue.isEnded(alertId)) return false;
    if (alert.status == AlertStatus.cancelled || alert.status == AlertStatus.composed) return false;
    return gatewayFor(alertId).any((g) => g.open) ||
        deliveriesFor(alertId).any((d) =>
            d.sendStatus == DeliveryState.pending || (d.sendStatus == DeliveryState.failed && simCanRetry(d)));
  }

  /// A failed alert not yet closed by the user, or whose journey is still open.
  /// Closing it never sends anything.
  bool alertClosable(String alertId) {
    final alert = alerts.where((a) => a.id == alertId).firstOrNull;
    if (alert == null || SosQueue.isEnded(alertId)) return false;
    if (alert.status == AlertStatus.failed) return true;
    final journey = _journey(alert.journeyId);
    return journey != null && journey.phase != 'completed';
  }

  /// "I am safe": ends an alert. Without [alertId], the live one. Also works
  /// after live sharing has stopped (2 h), so a queued SOS can always be stopped
  /// before it goes out late. With [notifySafe], each contact gets an all-clear.
  Future<void> endEmergency({bool notifySafe = false, String? alertId}) async {
    final id = alertId ?? emergencyAlertId;
    if (id == null) return;
    final live = id == emergencyAlertId;
    if (notifySafe) await _sendAllClear(id);
    // The user is safe: no SOS may go out late for this alert on any channel.
    await SosQueue.markEnded(id);
    final ended = alerts.where((item) => item.id == id).firstOrNull;
    if (ended != null && !ended.simulated) unawaited(SosGateway.cancel(ended));
    await _stopGateway(id, 'ended_by_user');
    _audit(id, t.emergencyEndedEvent);
    await _settleAlert(id);
    if (live) await _clearEmergency();
    // An alert that came from an overdue journey also closes that journey.
    final journeyId = alerts.where((item) => item.id == id).firstOrNull?.journeyId;
    final journey = _journey(journeyId);
    if (journey != null && journey.phase != 'completed') await _completeJourney(journey);
    if (live) await _syncTracking();
    notifyListeners();
  }

  /// Tells every contact the user is safe. Used after an SOS or an overdue alert.
  /// Same route as the SOS: Africa's Talking first, the SIM only as fallback.
  Future<void> _sendAllClear(String alertId) async {
    if (contacts.isEmpty) return;
    final now = DateTime.now();
    final text = safeMessage(name: fullName, at: now, french: lang == AppLang.fr);
    final result = await _routeFollowUp(alertId: alertId, kind: 'safe', text: text, at: now);
    _audit(alertId, t.followUpEvent(result));
  }

  /// One route for every message after the SOS itself (live position updates
  /// and the all-clear), the same order as the SOS:
  ///   1. Africa's Talking through the Mlinzi server (internet, Mlinzi pays);
  ///   2. the phone's SIM, only for contacts the server did not take, only on a
  ///      real phone, and not when the server may have sent it already (timeout).
  /// The emulator never uses its simulated SIM. Returns what really happened.
  Future<FollowUpResult> _routeFollowUp({
    required String alertId,
    required String kind,
    int seq = 0,
    required String text,
    double? lat,
    double? lon,
    double? accuracy,
    required DateTime at,
  }) async {
    if (alerts.where((a) => a.id == alertId).firstOrNull?.simulated ?? false) {
      return FollowUpResult(kind: kind, seq: seq, at: at, gateway: 0, sim: 0, notSent: 0, reason: 'demo', emulator: true);
    }
    final targets = contacts.toList();
    final emulator = await DeviceBridge.isEmulator();
    final taken = <String>{};
    String? reason;
    var unsure = false;
    if (SosGateway.enabledInBuild && targets.isNotEmpty) {
      // The server reads trusted contacts from Firestore: make sure these are there.
      await Future.wait(targets.map(FirebaseBackend.saveContact))
          .timeout(const Duration(seconds: 4), onTimeout: () => const []);
      final batch = await SosGateway.sendUpdate(
        alertId: alertId,
        kind: kind,
        seq: seq,
        lat: lat,
        lon: lon,
        accuracy: accuracy,
        at: at,
        french: lang == AppLang.fr,
        contactIds: [for (final c in targets) c.id],
      ).timeout(const Duration(seconds: 25), onTimeout: () => const GatewayBatch([], reason: 'gateway_timeout'));
      for (final o in batch.outcomes) {
        if (o.state == GatewayState.submitted || o.state == GatewayState.delivered || o.state == GatewayState.sending) {
          taken.add(o.contactId);
        } else {
          reason ??= o.reason;
        }
      }
      reason ??= batch.reason;
      // A timed-out call may still have been sent by the server: no SIM copy.
      unsure = batch.reason == 'gateway_timeout';
    }
    final rest = targets.where((c) => !taken.contains(c.id)).toList();
    var sim = 0;
    var opened = false;
    if (rest.isNotEmpty && !emulator && !unsure) {
      if (await SafetyPermissions.smsGranted()) {
        for (final c in rest) {
          final handoff = await DeviceBridge.sendSms(id: _uuid.v4(), phone: c.phone, body: text);
          if (handoff.submitted || handoff.pending) {
            sim += 1;
          } else {
            reason ??= handoff.error;
          }
        }
      } else if (kind == 'safe') {
        // Without SMS permission the user can still press Send themselves.
        opened = (await DeviceBridge.openSmsComposer(phones: [for (final c in rest) c.phone], body: text)).opened;
      }
    }
    final result = FollowUpResult(
      kind: kind,
      seq: seq,
      at: at,
      gateway: taken.length,
      sim: sim,
      notSent: targets.length - taken.length - sim,
      reason: reason,
      emulator: emulator && rest.isNotEmpty,
      composerOpened: opened,
    );
    debugPrint('MlinziFollowUp kind=$kind seq=$seq alert=$alertId gateway=${result.gateway} sim=$sim '
        'notSent=${result.notSent} reason=$reason emulator=$emulator unsure=$unsure');
    return result;
  }

  Future<void> _beginEmergency(SosAlert alert) async {
    emergencyAlertId = alert.id;
    emergencyStartedAt = DateTime.now();
    lastShareAt = DateTime.now();
    shareCount = 0;
    lastShare = null;
    _sharedLat = deviceLat;
    _sharedLon = deviceLon;
    _trails[alert.id] = [
      if (deviceLat != null && deviceLon != null) LatLng(deviceLat!, deviceLon!),
    ];
    await _saveEmergency();
    await _syncTracking();
    notifyListeners();
  }

  Future<void> _clearEmergency() async {
    emergencyAlertId = null;
    emergencyStartedAt = null;
    lastShareAt = null;
    shareCount = 0;
    lastShare = null;
    _sharedLat = null;
    _sharedLon = null;
    await AppPrefs.set('emergency', null);
  }

  Future<void> _saveEmergency() async {
    final id = emergencyAlertId;
    if (id == null) return;
    await AppPrefs.set('emergency', {
      'id': id,
      'startedAt': emergencyStartedAt?.millisecondsSinceEpoch,
      'lastShareAt': lastShareAt?.millisecondsSinceEpoch,
      'count': shareCount,
      'last': lastShare?.toMap(),
      'lat': _sharedLat,
      'lon': _sharedLon,
    });
  }

  void _restoreEmergency(Object? raw) {
    if (raw is! Map) return;
    final id = raw['id'] as String?;
    final started = raw['startedAt'] is int
        ? DateTime.fromMillisecondsSinceEpoch(raw['startedAt'] as int)
        : null;
    if (id == null || started == null) return;
    if (DateTime.now().difference(started) > shareLimit) {
      unawaited(AppPrefs.set('emergency', null));
      return;
    }
    emergencyAlertId = id;
    emergencyStartedAt = started;
    lastShareAt = raw['lastShareAt'] is int
        ? DateTime.fromMillisecondsSinceEpoch(raw['lastShareAt'] as int)
        : started;
    shareCount = (raw['count'] as num?)?.toInt() ?? 0;
    lastShare = FollowUpResult.fromMap(raw['last']);
    _sharedLat = (raw['lat'] as num?)?.toDouble();
    _sharedLon = (raw['lon'] as num?)?.toDouble();
    unawaited(_loadTrail(id));
  }

  /// Sends a position update when the phone has moved, or a slower heartbeat
  /// when it has not. Runs from the tracking tick, so it also works with the
  /// screen off while the foreground notification is shown.
  Future<void> _maybeShareEmergency() async {
    final id = emergencyAlertId;
    final started = emergencyStartedAt;
    if (id == null || started == null || _sharing) return;
    final now = DateTime.now();
    if (now.difference(started) > shareLimit) {
      _audit(id, t.emergencyExpiredEvent);
      await _clearEmergency();
      await _syncTracking();
      notifyListeners();
      return;
    }
    final lat = deviceLat;
    final lon = deviceLon;
    if (lat == null || lon == null) return;
    final since = now.difference(lastShareAt ?? started);
    final moved = (_sharedLat == null || _sharedLon == null)
        ? double.infinity
        : haversineMetres(_sharedLat!, _sharedLon!, lat, lon);
    final due = (since >= shareEvery && moved >= 60) || since >= shareIdle;
    if (!due || contacts.isEmpty) return;
    _sharing = true;
    try {
      shareCount += 1;
      final text = locationUpdateMessage(
        name: fullName,
        at: now,
        latitude: lat,
        longitude: lon,
        accuracy: _accuracy,
        sequence: shareCount,
        french: lang == AppLang.fr,
      );
      final result = await _routeFollowUp(
        alertId: id,
        kind: 'location',
        seq: shareCount,
        text: text,
        lat: lat,
        lon: lon,
        accuracy: _accuracy,
        at: now,
      );
      lastShare = result;
      lastShareAt = now;
      _sharedLat = lat;
      _sharedLon = lon;
      _audit(id, t.followUpEvent(result));
      await _saveEmergency();
      notifyListeners();
    } finally {
      _sharing = false;
    }
  }

  /// Starts, switches or stops GPS streaming to match what is active.
  Future<void> _syncTracking() async {
    if (!signedIn) {
      await _monitor.stop();
      return;
    }
    final journey = activeJourney;
    if (journey != null) {
      if (_monitor.mode != 'journey') {
        await _monitor.start(
          travelled: journey.travelledM,
          mode: 'journey',
          title: t.trackingTitle,
          text: emergencyActive ? t.emergencyTrackingText : t.journeyTrackingText,
        );
      }
      return;
    }
    if (emergencyActive) {
      if (_monitor.mode != 'emergency') {
        await _monitor.start(
          mode: 'emergency',
          title: t.trackingTitle,
          text: t.emergencyTrackingText,
        );
      }
      return;
    }
    if (_monitor.running) await _monitor.stop();
  }

  Future<void> _loadTrail(String id) async {
    try {
      final rows = await db.loadPoints(id);
      _trails[id] = [
        for (final row in rows)
          if (row['lat'] is num && row['lon'] is num)
            LatLng((row['lat'] as num).toDouble(), (row['lon'] as num).toDouble()),
      ];
    } catch (_) {}
  }

  /// Fetches or refreshes the road route for the active journey: on start,
  /// when the traveller leaves the line by more than ~150 m, and at most once
  /// a minute. Offline, the map keeps the last route or a straight line.
  Future<void> refreshRoute({bool force = false}) async {
    final journey = activeJourney;
    if (journey == null || journey.destinationLat == null || journey.destinationLon == null) return;
    final lat = deviceLat ?? journey.startLat;
    final lon = deviceLon ?? journey.startLon;
    if (lat == null || lon == null || routing || !online) return;
    final now = DateTime.now();
    if (!force && now.difference(_routeAt) < const Duration(seconds: 60)) return;
    routing = true;
    _routeAt = now;
    notifyListeners();
    final next = await RouteEstimate.driving(
      fromLat: lat,
      fromLon: lon,
      toLat: journey.destinationLat!,
      toLon: journey.destinationLon!,
    );
    routing = false;
    if (next != null && next.points.length >= 2) {
      route = next;
      _routeJourney = journey.id;
      routeProgress = RouteProgress.of(next.points, lat, lon);
    }
    notifyListeners();
  }

  void _updateRouteProgress() {
    final journey = activeJourney;
    final current = route;
    if (journey == null || current == null || _routeJourney != journey.id) {
      routeProgress = null;
      return;
    }
    final lat = deviceLat;
    final lon = deviceLon;
    if (lat == null || lon == null) return;
    routeProgress = RouteProgress.of(current.points, lat, lon);
    if ((routeProgress?.offRouteMetres ?? 0) > 150) unawaited(refreshRoute());
  }

  /// Gives more time before the safety check. Alarms move with it.
  Future<void> extendJourney(String id, int minutes) async {
    final journey = _journey(id);
    if (journey == null || journey.phase == 'completed') return;
    final base = journey.expectedArrival.isBefore(DateTime.now()) ? DateTime.now() : journey.expectedArrival;
    final next = journey.copyWith(
      expectedArrival: base.add(Duration(minutes: minutes)),
      phase: journey.phase == 'escalated' ? 'escalated' : 'active',
    );
    await _putJourney(next);
    await DeviceBridge.cancelSafety();
    await _refreshPlan(next, reschedule: true);
    _audit(id, t.journeyExtendedEvent(minutes));
    unawaited(_afterCloud('journey', id, () => FirebaseBackend.saveJourney(next)));
    notifyListeners();
  }

  /// Deletes stored GPS points (journeys and emergencies) from this phone.
  Future<int> clearLocationHistory() async {
    final count = await db.clearLocationHistory();
    _trails.clear();
    notifyListeners();
    return count;
  }

  /// Asks for SEND_SMS so an SOS can leave the phone without extra taps.
  Future<bool> ensureSmsPermission() async {
    if (await SafetyPermissions.smsGranted()) return true;
    return SafetyPermissions.request(SafetyNeed.sms);
  }

  Future<void> cancelSos() async {
    final id = _uuid.v4();
    final alert = SosAlert(
      id: id,
      createdAt: DateTime.now(),
      message: distressMessage,
      status: AlertStatus.cancelled,
      location: location,
      simulated: false,
      cancelled: true,
    );
    alerts = [alert, ...alerts];
    _audit(id, t.cancelledEvent);
    notifyListeners();
    await db.saveAlert(alert);
    unawaited(_afterCloud('alert', alert.id, () => FirebaseBackend.saveAlert(alert)));
  }

  Future<String?> startJourney(JourneyRecord journey, {required bool consented}) async {
    if (!consented) return t.trackingConsentRequired;
    if (activeJourney != null) return t.journeyAlreadyActive;
    final allowed = await _prepareTracking();
    if (!allowed) {
      location = LocationStatus.denied;
    }
    journeys = [journey, ...journeys];
    notifyListeners();
    await db.saveJourney(journey);
    await db.saveCheckin(
      id: _uuid.v4(),
      journeyId: journey.id,
      scheduledAt: journey.expectedArrival,
      escalationStatus: 'waiting',
    );
    await _refreshPlan(journey, reschedule: true);
    route = null;
    routeProgress = null;
    _trails[journey.id] = [
      if (journey.startLat != null && journey.startLon != null) LatLng(journey.startLat!, journey.startLon!),
    ];
    if (trackingEnabled) {
      await _monitor.stop();
      await _syncTracking();
    }
    unawaited(refreshRoute(force: true));
    unawaited(_afterCloud('journey', journey.id, () => FirebaseBackend.saveJourney(journey)));
    return null;
  }

  /// "I am safe". Closes the journey; if contacts were already alerted (overdue
  /// SMS or live sharing), they also get an all-clear SMS.
  Future<void> confirmArrival(String id) async {
    final journey = _journey(id);
    if (journey == null || journey.phase == 'completed') return;
    final alerted = journey.alertPreview || journey.phase == 'escalated';
    final emergency = emergencyAlertId;
    final linked = emergency != null &&
        alerts.where((item) => item.id == emergency).firstOrNull?.journeyId == id;
    if (linked) {
      // Ends live sharing, sends the all-clear and completes this journey.
      await endEmergency(notifySafe: true);
      return;
    }
    await _completeJourney(journey);
    if (alerted) {
      // The overdue alert of this journey, when the app recorded one.
      final alertId = alerts.where((item) => item.journeyId == id).firstOrNull?.id ?? id;
      await _sendAllClear(alertId);
    }
    notifyListeners();
  }

  Future<void> _completeJourney(JourneyRecord journey) async {
    final id = journey.id;
    final done = journey.copyWith(arrivedAt: DateTime.now(), phase: 'completed');
    await _putJourney(done);
    await db.saveCheckin(
      id: 'check-$id',
      journeyId: id,
      scheduledAt: journey.expectedArrival,
      response: 'safe',
      respondedAt: DateTime.now(),
      escalationStatus: 'resolved',
    );
    route = null;
    routeProgress = null;
    await _monitor.stop();
    await _syncTracking();
    await DeviceBridge.cancelSafety();
    await DeviceBridge.clearSafetyPlan();
    unawaited(FirebaseBackend.saveJourney(done));
    unawaited(FirebaseBackend.saveCheckin(
      journeyId: id,
      checkinId: 'check-$id',
      scheduledAt: journey.expectedArrival,
      response: 'safe',
      respondedAt: DateTime.now(),
      escalationStatus: 'resolved',
    ));
  }

  Future<SosAlert> needHelp(String journeyId) => activateSos(journeyId: journeyId);

  Future<SosAlert?> escalateJourney(String id) async {
    if (_sending.contains(id)) return null;
    final journey = _journey(id);
    if (journey == null || journey.phase == 'completed' || journey.alertPreview) return null;
    if (!escalationEnabled) return null;
    _sending.add(id);
    try {
    final alertId = 'overdue-$id';
    final body = overdueMessage(
      name: fullName,
      destination: journey.destination,
      expectedArrival: journey.expectedArrival,
      at: DateTime.now(),
      latitude: deviceLat ?? journey.startLat,
      longitude: deviceLon ?? journey.startLon,
      french: lang == AppLang.fr,
    );
    final alert = await _dispatch(
      alertId: alertId,
      body: body,
      journeyId: id,
      alertType: 'journey_overdue',
      targets: _targets(journey),
    );
    final handedOff = alert.status == AlertStatus.sent || alert.status == AlertStatus.composed;
    if (handedOff) {
      final current = _journey(id);
      if (current != null) {
        await _putJourney(current.copyWith(phase: 'escalated', alertPreview: true));
      }
      await DeviceBridge.cancelSafety();
      await _refreshPlan(_journey(id) ?? journey);
      // Contacts were just told the user is overdue: keep sending them the
      // position until the user says they are safe.
      if (!emergencyActive && alert.status == AlertStatus.sent) await _beginEmergency(alert);
    }
    return alert;
    } finally {
      _sending.remove(id);
    }
  }

  void setLocation(LocationStatus value) {
    location = value;
    notifyListeners();
  }

  void applyGps({required LocationStatus status, double? latitude, double? longitude}) {
    gpsChecked = true;
    location = status;
    final hasFix = status == LocationStatus.available && latitude != null && longitude != null;
    deviceLat = hasFix ? latitude : null;
    deviceLon = hasFix ? longitude : null;
    notifyListeners();
  }

  void saveChosenPlace({
    required String label,
    required double latitude,
    required double longitude,
    required bool fromGps,
  }) {
    placeName = label.trim();
    savedLat = latitude;
    savedLon = longitude;
    savedKind = fromGps ? SavedPlaceKind.gps : SavedPlaceKind.chosen;
    if (fromGps) {
      gpsChecked = true;
      location = LocationStatus.available;
      deviceLat = latitude;
      deviceLon = longitude;
    }
    unawaited(_persistProfile());
    notifyListeners();
  }

  String savedHeadline(S t) => placeName.trim().isEmpty ? t.noSavedLocation : placeName;

  String savedKindLabel(S t) => switch (savedKind) {
        SavedPlaceKind.none => t.notChosen,
        SavedPlaceKind.chosen => t.manualLocation,
        SavedPlaceKind.gps => t.savedFromGps,
      };

  String liveGpsLabel(S t) => gpsChecked ? t.locationLabel(location) : t.gpsUnchecked;

  void markJourneyAlertPreview(String id) {
    unawaited(escalateJourney(id));
  }

  String? updateProfile({required String name, required String email, required String place}) {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.isEmpty || (trimmedEmail.isNotEmpty && !_validEmail(trimmedEmail))) {
      return t.mockError;
    }
    fullName = trimmedName;
    if (trimmedEmail.isNotEmpty) this.email = trimmedEmail;
    final trimmedPlace = place.trim();
    if (trimmedPlace.isNotEmpty) placeName = trimmedPlace;
    unawaited(_persistProfile());
    notifyListeners();
    return null;
  }

  Future<void> setAvatar(Uint8List? bytes) async {
    avatarBytes = bytes;
    notifyListeners();
    await _persistProfile();
  }

  void setDistress(String value) {
    distressMessage = value.trim().isEmpty ? t.defaultMessage : value.trim();
    unawaited(_persistProfile());
    notifyListeners();
  }

  Future<void> setSafetyPrefs({required int grace, required int radius}) async {
    graceMinutes = grace.clamp(2, 120);
    destinationRadiusM = radius.clamp(50, 500);
    final settings = StoredSettings(
      graceMinutes: graceMinutes,
      destinationRadiusM: destinationRadiusM,
      escalationEnabled: escalationEnabled,
    );
    await db.saveSettings(settings);
    unawaited(FirebaseBackend.saveSettings(
      graceMinutes: graceMinutes,
      destinationRadiusM: destinationRadiusM,
      escalationEnabled: escalationEnabled,
    ));
    final active = activeJourney;
    if (active != null) await _refreshPlan(active, reschedule: true);
    notifyListeners();
  }

  String newId() => _uuid.v4();

  @override
  void dispose() {
    _linkSub?.cancel();
    _authSub?.cancel();
    unawaited(_monitor.stop());
    super.dispose();
  }

  Future<void> _restoreFirebaseUser(
    StoredProfile? profile,
    String uid,
    String accountEmail,
    String? displayName,
  ) async {
    final typed = accountEmail.trim();
    final same = profile != null &&
        uid.isNotEmpty &&
        profile.firebaseUid == uid &&
        profile.email.toLowerCase() == typed.toLowerCase();
    if (profile != null && !same) {
      await db.clearPersonalData();
      _clearLists();
    } else if (same) {
      _applyProfile(profile);
      contacts = await db.loadContacts();
      alerts = await db.loadAlerts();
      deliveries = await db.loadDeliveries();
      journeys = await db.loadJourneys();
      audit = await db.loadAudit();
    }
    firebaseUid = uid;
    email = typed;
    if (!same) {
      final named = displayName?.trim() ?? '';
      fullName = named.isNotEmpty
          ? named
          : (typed.contains('@') ? typed.split('@').first : t.guestName);
    }
    deviceOnly = false;
    _salt = null;
    _hash = null;
    signedIn = true;
    await _persistProfile();
  }

  String _authMessage(String code) {
    debugPrint('Firebase auth: $code');
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-login-credentials':
        return t.wrongPassword;
      case 'email-already-in-use':
        return t.emailInUse;
      case 'network-request-failed':
        return t.signInNeedsInternet;
      case 'too-many-requests':
        return t.tooManyAttempts;
      case 'weak-password':
        return t.shortPassword;
      case 'invalid-email':
        return t.invalidEmail;
      case 'operation-not-allowed':
      case 'firebase_unavailable':
        return t.authUnavailable;
      default:
        return t.authFailed;
    }
  }

  Future<void> _persistProfile() async {
    if (email.isEmpty) return;
    await db.saveProfile(
      StoredProfile(
        fullName: fullName,
        email: email,
        lang: lang.name,
        distressMessage: distressMessage,
        signedIn: signedIn,
        deviceOnly: deviceOnly,
        passwordHash: _hash,
        passwordSalt: _salt,
        firebaseUid: firebaseUid,
        placeName: placeName,
        savedLat: savedLat,
        savedLon: savedLon,
        savedKind: savedKind.name,
        avatar: avatarBytes,
      ),
    );
    unawaited(_afterCloud('profile', 'me', () => FirebaseBackend.saveProfile(
          fullName: fullName,
          distressMessage: distressMessage,
          lang: lang.name,
        )));
  }

  void _applyProfile(StoredProfile profile) {
    fullName = profile.fullName;
    email = profile.email;
    lang = profile.lang == 'en' ? AppLang.en : AppLang.fr;
    distressMessage = profile.distressMessage;
    deviceOnly = profile.deviceOnly;
    firebaseUid = profile.firebaseUid;
    _salt = profile.passwordSalt;
    _hash = profile.passwordHash;
    placeName = profile.placeName;
    savedLat = profile.savedLat;
    savedLon = profile.savedLon;
    savedKind = SavedPlaceKind.values.asNameMap()[profile.savedKind] ?? SavedPlaceKind.none;
    avatarBytes = profile.avatar;
  }

  Future<void> _reloadLists() async {
    contacts = await db.loadContacts();
    alerts = await db.loadAlerts();
    deliveries = await db.loadDeliveries();
    gatewayRows = await db.loadGatewayDeliveries();
    journeys = await db.loadJourneys();
    audit = await db.loadAudit();
    notifyListeners();
  }

  void _clearLists() {
    contacts = [];
    alerts = [];
    deliveries = [];
    gatewayRows = [];
    journeys = [];
    audit = [];
  }

  Future<SosAlert> _dispatch({
    required String alertId,
    required String body,
    required String alertType,
    required List<TrustedContact> targets,
    String? journeyId,
    bool composerFallback = false,
    bool force = false,
  }) async {
    final existing = alerts.where((item) => item.id == alertId).firstOrNull;
    if (!force &&
        existing != null &&
        existing.status != AlertStatus.pending &&
        existing.status != AlertStatus.failed) {
      return existing;
    }
    final demo = demoMode && await DeviceBridge.isEmulator();
    var alert = SosAlert(
      id: alertId,
      createdAt: existing?.createdAt ?? DateTime.now(),
      message: body,
      status: AlertStatus.pending,
      location: location,
      simulated: demo,
      latitude: deviceLat,
      longitude: deviceLon,
      accuracy: _accuracy,
      journeyId: journeyId,
      alertType: alertType,
    );
    alerts = [alert, ...alerts.where((item) => item.id != alert.id)];
    _audit(alert.id, t.activated);
    notifyListeners();
    await db.saveAlert(alert);
    if (demo) return _dispatchDemo(alert, targets);
    unawaited(DeviceBridge.scheduleSosQueue());
    if (targets.isEmpty) {
      alert = alert.copyWith(status: AlertStatus.failed);
      await _commitAlert(alert);
      return alert;
    }
    final emulator = await DeviceBridge.isEmulator();
    final gatewayOn = SosGateway.enabledInBuild;
    var simTargets = targets;
    if (gatewayOn) {
      // 1. Africa's Talking through the Mlinzi server (Mlinzi pays, needs internet).
      //    The SIM is used only for contacts the gateway could not take within ~20 s.
      await _queue.queueGateway(alert, targets);
      gatewayRows = await db.loadGatewayDeliveries();
      notifyListeners();
      // The server reads trusted contacts from Firestore: make sure these are there.
      await Future.wait(targets.map(FirebaseBackend.saveContact))
          .timeout(const Duration(seconds: 4), onTimeout: () => const []);
      // A new SOS (or a retry the user asked for) is always tried at once.
      await _runGateway(alert.id, fallback: false, force: true).timeout(const Duration(seconds: 20), onTimeout: () {});
      gatewayRows = await db.loadGatewayDeliveries();
      final covered = _gatewayCovered(alert.id);
      simTargets = targets.where((c) => !covered.contains(c.id)).toList();
      debugPrint('MlinziGateway dispatch: covered=${covered.length}/${targets.length} simFallback=${simTargets.length}');
    }
    if (emulator) {
      // The emulator's SIM and network are simulated: an SMS from here never
      // reaches a real phone and its receipts are fake. Never use or report it.
      _audit(alert.id, t.emulatorNoSimEvent);
      await _settleAlert(alert.id);
      return alerts.where((a) => a.id == alert.id).firstOrNull ?? alert;
    }
    if (simTargets.isEmpty) {
      await _settleAlert(alert.id);
      return alerts.where((a) => a.id == alert.id).firstOrNull ?? alert;
    }
    // 2. The phone's own SIM (needs airtime or an SMS bundle).
    // Normally granted beforehand (home screen / countdown), so no dialog here.
    final permissionGranted = await SafetyPermissions.smsGranted() || await SafetyPermissions.ensureSms();
    debugPrint('MlinziSms SOS dispatch: smsPermission=$permissionGranted targets=${simTargets.length}');
    if (!permissionGranted) {
      if (gatewayOn) {
        await _settleAlert(alert.id);
        return alerts.where((a) => a.id == alert.id).firstOrNull ?? alert;
      }
      return _recordComposer(alert: alert, targets: targets, body: body, failure: 'permission');
    }
    final sim = await _sendSim(alert, simTargets, body);
    final submitted = sim.submitted;
    final waiting = sim.waiting;
    final failedTargets = sim.failed;
    if (gatewayOn) {
      // The gateway keeps retrying in the background; the alert follows all rows.
      if (waiting) _audit(alert.id, t.deliveryAttempt);
      await _settleAlert(alert.id);
      _watchReceipts();
      return alerts.where((a) => a.id == alert.id).firstOrNull ?? alert;
    }
    if (!submitted && !waiting && composerFallback) {
      // No SIM, airplane mode or a refused carrier: let the user send by hand.
      return _recordComposer(alert: alert, targets: targets, body: body, failure: 'send_failed');
    }
    alert = alert.copyWith(
      status: submitted ? AlertStatus.sent : (waiting ? AlertStatus.pending : AlertStatus.failed),
    );
    if (waiting) _audit(alert.id, t.deliveryAttempt);
    if (failedTargets.isNotEmpty && (submitted || waiting)) _audit(alert.id, t.someFailedEvent(failedTargets.length));
    await _commitAlert(alert);
    _watchReceipts();
    return alert;
  }

  /// Contacts the gateway has taken (accepted, delivered or a send in flight):
  /// the SIM must not text them too.
  Set<String> _gatewayCovered(String alertId) => {
        for (final g in gatewayFor(alertId))
          if (g.state == GatewayState.submitted || g.state == GatewayState.delivered || g.state == GatewayState.sending)
            g.contactId,
      };

  /// Sends the alert by SIM SMS to [targets]. One delivery row per contact.
  Future<({bool submitted, bool waiting, List<TrustedContact> failed})> _sendSim(
    SosAlert alert,
    List<TrustedContact> targets,
    String body,
  ) async {
    var submitted = false;
    var waiting = false;
    final failedTargets = <TrustedContact>[];
    for (final contact in targets) {
      final prior = await db.deliveryFor(alert.id, contact.id);
      if (prior != null &&
          (prior.sendStatus == DeliveryState.submitted || prior.deliveryStatus == DeliveryState.delivered)) {
        submitted = true;
        continue;
      }
      // One id for both the record and the SMS, so the radio's sent/delivered
      // receipts (reported under this id) land on the right row.
      final deliveryId = prior?.id ?? _uuid.v4();
      final handoff = await DeviceBridge.sendSms(
        id: deliveryId,
        phone: contact.phone,
        body: body,
      );
      _sendAttempts[deliveryId] = (_sendAttempts[deliveryId] ?? 0) + 1;
      _handedAt[deliveryId] = DateTime.now();
      unawaited(_saveAttempts());
      debugPrint('MlinziSms dispatch ${contact.name}: submitted=${handoff.submitted} pending=${handoff.pending} error=${handoff.error}');
      // Handing the text to Android is not "sent": it stays pending until the
      // network answers through the sent receipt.
      final delivery = AlertDelivery(
        id: deliveryId,
        alertId: alert.id,
        contactId: contact.id,
        contactName: contact.name,
        phone: contact.phone,
        sendStatus: (handoff.submitted || handoff.pending) ? DeliveryState.pending : DeliveryState.failed,
        deliveryStatus: DeliveryState.unknown,
        updatedAt: DateTime.now(),
        error: (handoff.submitted || handoff.pending) ? null : handoff.error,
      );
      if (handoff.submitted || handoff.pending) waiting = true;
      if (!handoff.submitted && !handoff.pending) failedTargets.add(contact);
      deliveries = [delivery, ...deliveries.where((item) => item.id != delivery.id)];
      await db.saveDelivery(delivery);
      unawaited(_afterCloud('delivery', delivery.id, () => FirebaseBackend.saveDelivery(delivery)));
      if (delivery.sendStatus == DeliveryState.failed) unawaited(_freeCallBack(delivery));
    }
    return (submitted: submitted, waiting: waiting, failed: failedTargets);
  }

  // ---- Truthful delivery tracking ----
  // pending   = handed to Android, waiting for the network
  // submitted = the network accepted it (sent receipt OK)
  // delivered = the contact's phone confirmed it (delivery report, if the carrier sends one)
  // failed    = refused by the radio/network or no answer; retried automatically

  /// Retries spread over about 30 minutes so a weak or flapping network gets
  /// several chances without draining credit: 15 s, 30 s, 1, 2, 5, 10, 15 min.
  static const _maxAttempts = SosQueue.maxSimAttempts;
  static const _backoff = [15, 30, 60, 120, 300, 600, 900];

  /// How long after an alert its unsent messages are still retried.
  static const _queueWindow = SosQueue.simWindow;

  /// ISO country of the SIM, for the emergency numbers shown. Empty until read.
  String simCountry = '';

  CountryChannels get channels => channelsFor(simCountry);

  /// Free fallback per delivery row: 'sent', 'failed:<code>', 'unsupported' or 'trying'.
  final Map<String, String> callBackStatus = {};

  /// SMS from the SIM needs airtime or an SMS bundle. When it fails, a free
  /// Safaricom "Please Call Me" asks the contact to call back. It is fired once
  /// per contact per alert, in parallel with the SMS retries.
  Future<void> _freeCallBack(AlertDelivery item) async {
    if (callBackStatus.containsKey(item.id)) return;
    final alert = alerts.where((a) => a.id == item.alertId).firstOrNull;
    if (alert == null || alert.status == AlertStatus.cancelled) return;
    if (await DeviceBridge.isEmulator()) return; // simulated network: a USSD here reaches no one
    if (_gatewayCovered(item.alertId).contains(item.contactId)) return;
    final sim = await DeviceBridge.simInfo();
    simCountry = sim.country;
    final code = channelsFor(sim.country).callBackCode(sim.mccMnc, item.phone);
    if (code == null) {
      // No free single-step code for this network/contact: say so honestly.
      callBackStatus[item.id] = 'unsupported';
      notifyListeners();
      return;
    }
    callBackStatus[item.id] = 'trying';
    notifyListeners();
    final result = await DeviceBridge.runUssd(code);
    debugPrint('MlinziSms free call-back on ${sim.mccMnc}: ok=${result.ok} error=${result.error}');
    callBackStatus[item.id] = result.ok
        ? 'sent'
        : (result.error == 'unsupported_android' ? 'unsupported' : 'failed:${result.error}');
    _audit(
      alert.id,
      result.ok ? t.callBackSentEvent(item.contactName) : t.callBackFailedEvent(item.contactName),
    );
    notifyListeners();
  }
  static const _noAnswerAfter = Duration(seconds: 90);
  final Map<String, int> _sendAttempts = {};
  final Map<String, DateTime> _handedAt = {};
  Timer? _receiptWatch;

  /// Polls the radio receipts while any message is still on its way, even when
  /// the alert screen is not open.
  void _watchReceipts() {
    _receiptWatch ??= Timer.periodic(const Duration(seconds: 3), (_) async {
      await _applyReceipts();
      await _expireSilentSends();
      final open = deliveries.any((item) => item.sendStatus == DeliveryState.pending);
      if (!open) {
        _receiptWatch?.cancel();
        _receiptWatch = null;
      }
    });
  }

  /// A send with no answer from the network after 90 s is treated as failed
  /// (and retried) instead of being left looking successful.
  Future<void> _expireSilentSends() async {
    final now = DateTime.now();
    for (final item in deliveries.where((d) => d.sendStatus == DeliveryState.pending).toList()) {
      final handed = _handedAt[item.id] ?? item.updatedAt;
      if (now.difference(handed) < _noAnswerAfter) continue;
      await _markSendFailed(item, 'no_confirmation');
    }
  }

  Future<void> _markSendFailed(AlertDelivery item, String error) async {
    final index = deliveries.indexWhere((d) => d.id == item.id);
    if (index < 0) return;
    final failed = deliveries[index].copyWith(
      sendStatus: DeliveryState.failed,
      error: error,
      updatedAt: DateTime.now(),
    );
    deliveries[index] = failed;
    await db.saveDelivery(failed);
    unawaited(FirebaseBackend.saveDelivery(failed));
    await _settleAlert(failed.alertId);
    _scheduleRetry(failed);
    unawaited(_freeCallBack(failed));
  }

  /// Errors where trying again can help: no signal, radio briefly off,
  /// generic carrier failure, or no answer at all.
  bool _retryable(String? error) {
    if (error == null) return true;
    return error == 'no_confirmation' ||
        error == 'timeout' ||
        error == 'result_1' ||
        error == 'result_2' ||
        error == 'result_4' ||
        error.startsWith('result_');
  }

  void _scheduleRetry(AlertDelivery item) {
    final tries = _sendAttempts[item.id] ?? 1;
    if (tries >= _maxAttempts || !_retryable(item.error) || SosQueue.isEnded(item.alertId)) return;
    if (_gatewayCovered(item.alertId).contains(item.contactId)) return; // no duplicate SMS
    final alert = alerts.where((a) => a.id == item.alertId).firstOrNull;
    if (alert == null || alert.status == AlertStatus.cancelled || alert.status == AlertStatus.composed) return;
    final wait = _backoff[(tries - 1).clamp(0, _backoff.length - 1)];
    Timer(Duration(seconds: wait), () => unawaited(_resend(item.id)));
  }

  void _restoreAttempts(Object? raw) {
    if (raw is! Map) return;
    raw.forEach((key, value) {
      if (key is String && value is num) _sendAttempts[key] = value.toInt();
    });
  }

  Future<void> _saveAttempts() => AppPrefs.set('smsAttempts', Map<String, int>.from(_sendAttempts));

  bool _resuming = false;

  /// Offline-first queue: every alert and delivery row is already in SQLite.
  /// On start-up and when the network changes, rows of recent alerts that never
  /// reached the network are sent again (within the attempt budget).
  Future<void> _resumeQueue() async {
    if (_resuming) return;
    _resuming = true;
    unawaited(_runGateway(null));
    try {
      if (await DeviceBridge.isEmulator()) return; // no SIM retries on the emulator
      final now = DateTime.now();
      for (final item in deliveries.toList()) {
        final alert = alerts.where((a) => a.id == item.alertId).firstOrNull;
        if (alert == null || alert.status == AlertStatus.cancelled || alert.status == AlertStatus.composed) continue;
        if (now.difference(alert.createdAt) > _queueWindow || SosQueue.isEnded(alert.id)) continue;
        if (_gatewayCovered(alert.id).contains(item.contactId)) continue; // the gateway has it
        if ((_sendAttempts[item.id] ?? 1) >= _maxAttempts) continue;
        final stuck = item.sendStatus == DeliveryState.pending &&
            now.difference(_handedAt[item.id] ?? item.updatedAt) > _noAnswerAfter;
        if (stuck) {
          await _markSendFailed(item, 'no_confirmation');
        } else if (item.sendStatus == DeliveryState.failed && _retryable(item.error)) {
          await _resend(item.id);
        }
      }
    } finally {
      _resuming = false;
    }
  }

  Future<void> _resend(String deliveryId) async {
    final index = deliveries.indexWhere((d) => d.id == deliveryId);
    if (index < 0) return;
    final item = deliveries[index];
    if (item.sendStatus != DeliveryState.failed || SosQueue.isEnded(item.alertId)) return;
    if (await DeviceBridge.isEmulator()) return; // simulated SIM: never retried there
    if (_gatewayCovered(item.alertId).contains(item.contactId)) return; // no duplicate SMS
    final alert = alerts.where((a) => a.id == item.alertId).firstOrNull;
    if (alert == null || alert.status == AlertStatus.cancelled) return;
    final handoff = await DeviceBridge.sendSms(id: item.id, phone: item.phone, body: alert.message);
    _sendAttempts[item.id] = (_sendAttempts[item.id] ?? 0) + 1;
    _handedAt[item.id] = DateTime.now();
    unawaited(_saveAttempts());
    final ok = handoff.submitted || handoff.pending;
    final next = item.copyWith(
      sendStatus: ok ? DeliveryState.pending : DeliveryState.failed,
      error: ok ? null : handoff.error,
      updatedAt: DateTime.now(),
    );
    deliveries[index] = next;
    await db.saveDelivery(next);
    unawaited(FirebaseBackend.saveDelivery(next));
    _audit(alert.id, t.retryEvent(item.contactName, _sendAttempts[item.id] ?? 1));
    await _settleAlert(alert.id);
    if (ok) {
      _watchReceipts();
    } else {
      _scheduleRetry(next);
    }
    notifyListeners();
  }

  /// Gateway passes run one after another (never skipped), so a new SOS always
  /// gets its own pass before the SIM fallback is decided.
  Future<void> _gatewayChain = Future.value();

  /// One pass of the internet gateway for [alertId] (or every open alert).
  /// With [fallback], contacts the gateway could not take get a SIM SMS.
  Future<void> _runGateway(String? alertId, {bool fallback = true, bool force = false}) {
    if (!SosGateway.enabledInBuild) return Future.value();
    final next = _gatewayChain.then((_) => _gatewayPass(alertId, fallback: fallback, force: force));
    _gatewayChain = next.catchError((Object e) => debugPrint('MlinziGateway pass failed: $e'));
    return _gatewayChain;
  }

  Future<void> _gatewayPass(String? alertId, {required bool fallback, bool force = false}) async {
    final before = {for (final g in gatewayRows) '${g.alertId}/${g.contactId}': g.state};
    final open = await _queue.runGateway(onlyAlertId: alertId, force: force);
    gatewayRows = await db.loadGatewayDeliveries();
    deliveries = await db.loadDeliveries();
    for (final g in gatewayRows) {
      final was = before['${g.alertId}/${g.contactId}'];
      if (was == g.state) continue;
      if (g.state == GatewayState.submitted) _audit(g.alertId, t.gatewaySubmittedEvent(g.contactName));
      if (g.state == GatewayState.delivered) _audit(g.alertId, t.deliveredEvent(g.contactName));
    }
    final ids = gatewayRows.map((g) => g.alertId).toSet().where((id) => alertId == null || id == alertId);
    for (final id in ids) {
      if (fallback) await _simFallback(id);
      await _settleAlert(id);
    }
    if (open) {
      unawaited(DeviceBridge.scheduleSosQueue());
      // While the app is open, look again in a minute (reports, reconnection).
      Timer(const Duration(minutes: 1), () => unawaited(_runGateway(alertId)));
    }
    notifyListeners();
  }

  /// SIM SMS for contacts of an open alert that the gateway has not taken and
  /// that have no SIM attempt yet (for example: no internet at SOS time).
  Future<void> _simFallback(String alertId) async {
    final alert = alerts.where((a) => a.id == alertId).firstOrNull;
    if (alert == null || !SosQueue.alertOpen(alert, SosQueue.gatewayWindow, DateTime.now())) return;
    if (await DeviceBridge.isEmulator()) return;
    final covered = _gatewayCovered(alertId);
    final tried = deliveriesFor(alertId).map((d) => d.contactId).toSet();
    final waitingRows = gatewayFor(alertId)
        .where((g) => !covered.contains(g.contactId) && !tried.contains(g.contactId))
        .where((g) => g.attempts > 0 || g.reason != null)
        .map((g) => g.contactId)
        .toSet();
    if (waitingRows.isEmpty) return;
    if (!await SafetyPermissions.smsGranted()) return;
    final targets = contacts.where((c) => waitingRows.contains(c.id)).toList();
    if (targets.isEmpty) return;
    debugPrint('MlinziGateway SIM fallback for ${targets.length} contact(s)');
    await _sendSim(alert, targets, alert.message);
    _watchReceipts();
  }

  Future<void> _stopGateway(String alertId, String reason) async {
    for (final g in gatewayFor(alertId).where((g) => g.open)) {
      await db.saveGatewayDelivery(
        g.copyWith(state: GatewayState.failed, reason: reason, retryable: false, updatedAt: DateTime.now()),
      );
    }
    gatewayRows = await db.loadGatewayDeliveries();
  }

  /// Alert status follows its rows: sent once the network accepted at least one
  /// message, pending while any is still on its way, failed otherwise.
  Future<void> _settleAlert(String alertId) async {
    final alert = alerts.where((item) => item.id == alertId).firstOrNull;
    if (alert == null || alert.status == AlertStatus.composed || alert.status == AlertStatus.cancelled) return;
    final rows = deliveriesFor(alertId);
    final gateway = gatewayFor(alertId);
    final anyOut = rows.any((item) =>
            item.sendStatus == DeliveryState.submitted || item.deliveryStatus == DeliveryState.delivered) ||
        gateway.any((g) => g.state == GatewayState.submitted || g.state == GatewayState.delivered);
    final anyWaiting = rows.any((item) =>
            item.sendStatus == DeliveryState.pending || (item.sendStatus == DeliveryState.failed && simCanRetry(item))) ||
        gateway.any((g) => g.open);
    if (anyWaiting) unawaited(DeviceBridge.scheduleSosQueue());
    // Ended by the user ("I am safe") before anything left the phone: nothing
    // more will be tried, so it is not "pending" and not a failure either.
    final handed = rows.any((item) => item.sendStatus == DeliveryState.pending);
    if (SosQueue.isEnded(alertId) && !anyOut && !handed) {
      if (alert.status != AlertStatus.cancelled) await _commitAlert(alert.copyWith(status: AlertStatus.cancelled));
      return;
    }
    final next = anyOut ? AlertStatus.sent : (anyWaiting ? AlertStatus.pending : AlertStatus.failed);
    if (next != alert.status) await _commitAlert(alert.copyWith(status: next));
  }

  Future<SosAlert> _recordComposer({
    required SosAlert alert,
    required List<TrustedContact> targets,
    required String body,
    String? failure,
  }) async {
    final handoff = await DeviceBridge.openSmsComposer(
      phones: [for (final contact in targets) contact.phone],
      body: body,
    );
    for (final contact in targets) {
      final prior = await db.deliveryFor(alert.id, contact.id);
      final delivery = AlertDelivery(
        id: prior?.id ?? _uuid.v4(),
        alertId: alert.id,
        contactId: contact.id,
        contactName: contact.name,
        phone: contact.phone,
        sendStatus: handoff.opened ? DeliveryState.opened : DeliveryState.failed,
        deliveryStatus: DeliveryState.unknown,
        updatedAt: DateTime.now(),
        error: handoff.opened ? null : (failure ?? handoff.error),
      );
      deliveries = [delivery, ...deliveries.where((item) => item.id != delivery.id)];
      await db.saveDelivery(delivery);
      unawaited(_afterCloud('delivery', delivery.id, () => FirebaseBackend.saveDelivery(delivery)));
    }
    final next = alert.copyWith(status: handoff.opened ? AlertStatus.composed : AlertStatus.failed);
    if (handoff.opened) _audit(next.id, t.smsOpened);
    await _commitAlert(next);
    return next;
  }

  /// Demonstration only: local, clearly labelled rows. No gateway, no SIM, no cloud copy.
  Future<SosAlert> _dispatchDemo(SosAlert alert, List<TrustedContact> targets) async {
    Future<void> save(SosAlert a) async {
      alerts = [a, ...alerts.where((item) => item.id != a.id)];
      await db.saveAlert(a);
      notifyListeners();
    }
    if (targets.isEmpty) {
      final failed = alert.copyWith(status: AlertStatus.failed);
      await save(failed);
      return failed;
    }
    _audit(alert.id, t.demoEvent);
    AlertDelivery row(TrustedContact c, DeliveryState delivery) => AlertDelivery(
          id: 'demo-${alert.id}-${c.id}',
          alertId: alert.id,
          contactId: c.id,
          contactName: c.name,
          phone: c.phone,
          sendStatus: DeliveryState.submitted,
          deliveryStatus: delivery,
          updatedAt: DateTime.now(),
        );
    for (final c in targets) {
      final d = row(c, DeliveryState.unknown);
      deliveries = [d, ...deliveries.where((item) => item.id != d.id)];
      await db.saveDelivery(d);
    }
    final sent = alert.copyWith(status: AlertStatus.sent);
    await save(sent);
    unawaited(Future<void>.delayed(const Duration(seconds: 3), () async {
      for (final c in targets) {
        final d = row(c, DeliveryState.delivered);
        if (!deliveries.any((item) => item.id == d.id)) continue;
        deliveries = [d, ...deliveries.where((item) => item.id != d.id)];
        await db.saveDelivery(d);
      }
      notifyListeners();
    }));
    return sent;
  }

  Future<void> _commitAlert(SosAlert alert) async {
    alerts = [alert, ...alerts.where((item) => item.id != alert.id)];
    await db.saveAlert(alert);
    unawaited(_afterCloud('alert', alert.id, () => FirebaseBackend.saveAlert(alert)));
    notifyListeners();
  }

  List<TrustedContact> _targets(JourneyRecord? journey) {
    final ids = journey?.contactIds ?? const <String>[];
    if (ids.isEmpty) return contacts;
    return contacts.where((item) => ids.contains(item.id)).toList();
  }

  Future<void> _refreshPlan(JourneyRecord journey, {bool reschedule = false}) async {
    if (journey.phase == 'completed') {
      await DeviceBridge.clearSafetyPlan();
      return;
    }
    final arrival = journey.expectedArrival;
    final grace = Duration(minutes: graceMinutes);
    final checkAt = arrival;
    final remindAt = arrival.add(Duration(minutes: (graceMinutes / 2).ceil()));
    final escalateAt = arrival.add(grace);
    final body = overdueMessage(
      name: fullName,
      destination: journey.destination,
      expectedArrival: arrival,
      at: DateTime.now(),
      latitude: deviceLat,
      longitude: deviceLon,
      french: lang == AppLang.fr,
    );
    final phones = _targets(journey).map((item) => item.phone).toList();
    await DeviceBridge.writeSafetyPlan({
      'journeyId': journey.id,
      'alertId': 'overdue-${journey.id}',
      'phase': journey.phase,
      'checkAt': checkAt.millisecondsSinceEpoch,
      'remindAt': remindAt.millisecondsSinceEpoch,
      'escalateAt': escalationEnabled ? escalateAt.millisecondsSinceEpoch : 0,
      'message': body,
      'phones': phones,
      // App closed at the deadline: the native alarm tries the Mlinzi gateway
      // first (OverdueWorker), the SIM only for contacts it did not take.
      'gateway': SosGateway.enabledInBuild,
      // Native notifications (arrival check, overdue result) use the app language.
      'lang': lang.name,
    });
    if (reschedule && (journey.phase == 'active' || journey.phase == 'safety')) {
      await DeviceBridge.scheduleSafety(
        checkAt: checkAt.millisecondsSinceEpoch,
        remindAt: remindAt.millisecondsSinceEpoch,
        escalateAt: escalationEnabled ? escalateAt.millisecondsSinceEpoch : 0,
      );
    }
  }

  void _onFix(Position position, double added, double total) {
    _accuracy = position.accuracy;
    _lastFixAt = DateTime.now();
    speedMps = _speedFrom(position);
    heading = position.heading >= 0 && (speedMps ?? 0) > 0.8 && position.speed > 0.8 ? position.heading : heading;
    gpsChecked = true;
    location = LocationStatus.available;
    deviceLat = position.latitude;
    deviceLon = position.longitude;
    final here = LatLng(position.latitude, position.longitude);
    final emergency = emergencyAlertId;
    if (emergency != null && position.accuracy <= 100) {
      final trail = _trails.putIfAbsent(emergency, () => []);
      if (trail.isEmpty || haversineMetres(trail.last.latitude, trail.last.longitude, here.latitude, here.longitude) >= 8) {
        trail.add(here);
        unawaited(db.savePoint(
          id: _uuid.v4(),
          journeyId: emergency,
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          travelledM: 0,
          at: position.timestamp,
        ));
      }
      final now = DateTime.now();
      if (online && now.difference(_lastCloudAlertPoint) >= const Duration(seconds: 30)) {
        _lastCloudAlertPoint = now;
        unawaited(FirebaseBackend.saveAlertPoint(
          alertId: emergency,
          pointId: _uuid.v4(),
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          at: position.timestamp,
        ));
      }
    }
    final journey = activeJourney;
    if (journey == null) {
      _notifyThrottled();
      return;
    }
    if (added > 0 || trailFor(journey.id).isEmpty) {
      _trails.putIfAbsent(journey.id, () => []).add(here);
    }
    _updateRouteProgress();
    if (route == null) unawaited(refreshRoute());
    final updated = journey.copyWith(
      travelledM: total,
      startLat: journey.startLat ?? position.latitude,
      startLon: journey.startLon ?? position.longitude,
    );
    journeys = [updated, ...journeys.where((item) => item.id != updated.id)];
    if (added > 0) {
      unawaited(db.saveJourney(updated));
      unawaited(db.savePoint(
        id: _uuid.v4(),
        journeyId: updated.id,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        travelledM: total,
        at: position.timestamp,
      ));
      unawaited(_refreshPlan(updated));
      final now = DateTime.now();
      if (now.difference(_lastCloudPoint) >= const Duration(minutes: 2)) {
        _lastCloudPoint = now;
        final pointId = _uuid.v4();
        unawaited(FirebaseBackend.saveJourneyPoint(
          journeyId: updated.id,
          pointId: pointId,
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          travelledM: total,
          at: position.timestamp,
        ));
      }
    }
    _maybeSafety(updated);
    _notifyThrottled();
  }

  ({double lat, double lon, DateTime at})? _previousFix;

  /// GPS speed when the chip reports it; otherwise distance over time between
  /// the last two fixes (some phones and emulators always report 0).
  double? _speedFrom(Position position) {
    final previous = _previousFix;
    _previousFix = (lat: position.latitude, lon: position.longitude, at: position.timestamp);
    if (position.speed > 0) return position.speed;
    if (previous == null) return position.speed >= 0 ? 0 : null;
    final seconds = position.timestamp.difference(previous.at).inMilliseconds / 1000;
    if (seconds < 1 || seconds > 120) return speedMps;
    final metres = haversineMetres(previous.lat, previous.lon, position.latitude, position.longitude);
    if (metres < 3) return 0;
    return (metres / seconds).clamp(0, 70).toDouble();
  }

  void _notifyThrottled() {
    if (DateTime.now().difference(_lastUi) > const Duration(milliseconds: 900)) {
      _lastUi = DateTime.now();
      notifyListeners();
    }
  }

  void _onTick() {
    unawaited(_applyReceipts());
    if (emergencyActive) unawaited(_maybeShareEmergency());
    final journey = activeJourney;
    if (journey == null) {
      _notifyThrottled();
      return;
    }
    _maybeSafety(journey);
    final now = DateTime.now();
    // Escalate on time from the live tracker. The native alarm is only a backup
    // for when Android has killed the app: without the "exact alarms" permission
    // Android may deliver it minutes late. Once this sends, the plan is marked
    // escalated and the native alarm is cancelled, so contacts get one message.
    if (escalationEnabled &&
        !journey.alertPreview &&
        journey.phase != 'escalated' &&
        !now.isBefore(journey.expectedArrival.add(Duration(minutes: graceMinutes)))) {
      unawaited(escalateJourney(journey.id));
    }
    unawaited(_importNative());
    if (now.difference(_lastUi) > const Duration(seconds: 2)) {
      _lastUi = now;
      notifyListeners();
    }
  }

  void _maybeSafety(JourneyRecord journey) {
    if (journey.phase != 'active') return;
    final now = DateTime.now();
    final elapsed = now.difference(journey.startedAt);
    final due = !now.isBefore(journey.expectedArrival);
    final near = _near(journey) && elapsed >= const Duration(minutes: 2);
    if (due || near) {
      final next = journey.copyWith(phase: 'safety');
      journeys = [next, ...journeys.where((item) => item.id != next.id)];
      unawaited(db.saveJourney(next));
      unawaited(_refreshPlan(next));
      notifyListeners();
    }
  }

  bool _near(JourneyRecord journey) {
    final lat = journey.destinationLat;
    final lon = journey.destinationLon;
    final hereLat = deviceLat;
    final hereLon = deviceLon;
    if (lat == null || lon == null || hereLat == null || hereLon == null) return false;
    final accuracy = _accuracy ?? 999;
    if (accuracy > 80) return false;
    final metres = haversineMetres(hereLat, hereLon, lat, lon);
    final radius = destinationRadiusM > accuracy * 2 ? destinationRadiusM.toDouble() : accuracy * 2;
    return metres <= radius;
  }

  Future<void> _putJourney(JourneyRecord journey) async {
    journeys = [journey, ...journeys.where((item) => item.id != journey.id)];
    await db.saveJourney(journey);
    notifyListeners();
  }

  JourneyRecord? _journey(String? id) {
    if (id == null) return null;
    for (final journey in journeys) {
      if (journey.id == id) return journey;
    }
    return null;
  }

  Future<void> _readFix({bool precise = false}) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        gpsChecked = true;
        location = LocationStatus.unavailable;
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        gpsChecked = true;
        location = LocationStatus.denied;
        return;
      }
      // A recent cached fix answers instantly; a fresh one replaces it if it arrives in time.
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null &&
            DateTime.now().difference(last.timestamp) < const Duration(minutes: 3) &&
            deviceLat == null) {
          _accuracy = last.accuracy;
          applyGps(status: LocationStatus.available, latitude: last.latitude, longitude: last.longitude);
        }
      } catch (_) {}
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: precise ? LocationAccuracy.best : LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 7),
        ),
      );
      _accuracy = position.accuracy;
      _lastFixAt = DateTime.now();
      applyGps(status: LocationStatus.available, latitude: position.latitude, longitude: position.longitude);
    } catch (_) {
      gpsChecked = true;
      if (location != LocationStatus.available) location = LocationStatus.unavailable;
    }
  }

  Future<bool> _prepareTracking() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return false;
      }
      try {
        await Permission.notification.request();
      } catch (_) {}
      try {
        await Permission.locationAlways.request();
      } catch (_) {}
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _applyReceipts() async {
    final receipts = await DeviceBridge.drainReceipts();
    if (receipts.isEmpty) return;
    for (final receipt in receipts) {
      debugPrint('MlinziSms receipt ${receipt.kind} ok=${receipt.ok} error=${receipt.error}');
      final index = deliveries.indexWhere((item) => item.id == receipt.id);
      if (index < 0) continue;
      final current = deliveries[index];
      final next = receipt.kind == 'delivered'
          ? current.copyWith(
              deliveryStatus: receipt.ok ? DeliveryState.delivered : DeliveryState.failed,
              error: receipt.error,
              updatedAt: DateTime.now(),
            )
          : current.copyWith(
              sendStatus: receipt.ok ? DeliveryState.submitted : DeliveryState.failed,
              error: receipt.error,
              updatedAt: DateTime.now(),
            );
      deliveries[index] = next;
      await db.saveDelivery(next);
      unawaited(FirebaseBackend.saveDelivery(next));
      if (receipt.kind == 'sent' && receipt.ok) _audit(next.alertId, t.networkAcceptedEvent(next.contactName));
      if (receipt.kind == 'delivered' && receipt.ok) _audit(next.alertId, t.deliveredEvent(next.contactName));
      if (receipt.kind == 'sent' && !receipt.ok) {
        _scheduleRetry(next);
        unawaited(_freeCallBack(next));
      }
    }
    final touched = {
      for (final receipt in receipts)
        ...deliveries.where((item) => item.id == receipt.id).map((item) => item.alertId),
    };
    for (final alertId in touched) {
      await _settleAlert(alertId);
    }
    notifyListeners();
  }

  /// Public so the alert screen can pull fresh sent/delivered receipts.
  Future<void> refreshReceipts() => _applyReceipts();

  Future<void> _importNative() async {
    final raw = await DeviceBridge.readNativeResult();
    if (raw == null) return;
    final journeyId = raw['journeyId'] as String?;
    final alertId = raw['alertId'] as String? ?? (journeyId == null ? null : 'overdue-$journeyId');
    if (alertId == null) return;
    final message = raw['message'] as String? ?? distressMessage;
    if (alerts.every((item) => item.id != alertId)) {
      final alert = SosAlert(
        id: alertId,
        createdAt: DateTime.now(),
        message: message,
        status: AlertStatus.pending,
        location: location,
        simulated: false,
        latitude: deviceLat,
        longitude: deviceLon,
        journeyId: journeyId,
        alertType: 'journey_overdue',
      );
      alerts = [alert, ...alerts];
      await db.saveAlert(alert);
    }
    final results = raw['results'];
    var submitted = false;
    if (results is List) {
      for (final item in results) {
        if (item is! Map) continue;
        final phone = item['phone']?.toString() ?? '';
        final ok = item['ok'] == true;
        final contact = contacts.where((entry) => entry.phone == phone).firstOrNull;
        final delivery = AlertDelivery(
          id: _uuid.v4(),
          alertId: alertId,
          contactId: contact?.id ?? phone,
          contactName: contact?.name ?? phone,
          phone: phone,
          sendStatus: ok ? DeliveryState.submitted : DeliveryState.failed,
          deliveryStatus: DeliveryState.unknown,
          updatedAt: DateTime.now(),
          error: item['error']?.toString(),
        );
        final prior = await db.deliveryFor(alertId, delivery.contactId);
        if (prior != null && prior.sendStatus == DeliveryState.submitted) {
          submitted = true;
          continue;
        }
        deliveries = [delivery, ...deliveries];
        await db.saveDelivery(delivery);
        if (ok) submitted = true;
      }
    }
    // The background gateway run may have recorded rows for this alert too.
    gatewayRows = await db.loadGatewayDeliveries();
    alerts = await db.loadAlerts();
    if (_gatewayCovered(alertId).isNotEmpty) submitted = true;
    final alert = alerts.where((item) => item.id == alertId).firstOrNull;
    if (alert != null) {
      if (gatewayFor(alertId).isNotEmpty) {
        await _settleAlert(alertId);
      } else {
        await _commitAlert(alert.copyWith(status: submitted ? AlertStatus.sent : AlertStatus.failed));
      }
    }
    if (submitted && journeyId != null) {
      final journey = _journey(journeyId);
      if (journey != null && journey.phase != 'completed') {
        await _putJourney(journey.copyWith(phase: 'escalated', alertPreview: true));
        final sent = alerts.where((item) => item.id == alertId).firstOrNull;
        if (!emergencyActive && sent != null) await _beginEmergency(sent);
      }
    }
  }

  Future<void> _afterCloud(String entity, String id, Future<bool> Function() push) async {
    await db.enqueue(entity, id);
    final ok = await push();
    if (ok) await db.completeSync(entity, id);
  }

  Future<void> _flush() async {
    if (!usingFirebase) return;
    final pending = await db.pendingSync();
    for (final item in pending) {
      final entity = item['entity'] as String? ?? '';
      final id = item['entity_id'] as String? ?? '';
      final ok = await _pushEntity(entity, id);
      if (ok) await db.completeSync(entity, id);
    }
  }

  Future<bool> _pushEntity(String entity, String id) async {
    switch (entity) {
      case 'profile':
        return FirebaseBackend.saveProfile(
          fullName: fullName,
          distressMessage: distressMessage,
          lang: lang.name,
        );
      case 'contact':
        final contact = contacts.where((item) => item.id == id).firstOrNull;
        if (contact == null) return FirebaseBackend.removeContact(id);
        return FirebaseBackend.saveContact(contact);
      case 'alert':
        final alert = alerts.where((item) => item.id == id).firstOrNull;
        if (alert == null) return true;
        return FirebaseBackend.saveAlert(alert);
      case 'delivery':
        final delivery = deliveries.where((item) => item.id == id).firstOrNull;
        if (delivery == null) return true;
        return FirebaseBackend.saveDelivery(delivery);
      case 'journey':
        final journey = _journey(id);
        if (journey == null) return true;
        return FirebaseBackend.saveJourney(journey);
      default:
        return true;
    }
  }

  Future<bool> _internet() async {
    await refreshLink();
    return online;
  }

  void _audit(String alertId, String label) {
    final event = AuditEvent(id: _uuid.v4(), alertId: alertId, label: label, at: DateTime.now());
    audit = [event, ...audit];
    unawaited(db.saveAudit(event));
    unawaited(FirebaseBackend.saveAudit(event));
  }

  bool _validEmail(String value) => RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim());
}
