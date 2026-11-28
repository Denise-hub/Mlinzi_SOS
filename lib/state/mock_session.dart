import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../l10n/strings.dart';
import '../models/models.dart';

class MockSession extends ChangeNotifier {
  MockSession();

  final _uuid = const Uuid();

  AppLang lang = AppLang.fr;
  bool signedIn = false;
  String fullName = 'Utilisateur Mlinzi';
  String email = '';
  LocationStatus location = LocationStatus.unavailable;
  String distressMessage = const S(AppLang.fr).defaultMessage;
  List<TrustedContact> contacts = [];
  List<SosAlert> alerts = [];
  List<AuditEvent> audit = [];

  S get t => S(lang);

  void setLang(AppLang value) {
    final previous = t.defaultMessage;
    lang = value;
    if (distressMessage == previous) {
      distressMessage = t.defaultMessage;
    }
    notifyListeners();
  }

  bool signIn({required String email, required String password}) {
    if (!_validEmail(email) || password.length < 6) return false;
    this.email = email.trim();
    if (fullName.isEmpty || fullName == 'Utilisateur Mlinzi') {
      fullName = email.split('@').first;
    }
    signedIn = true;
    notifyListeners();
    return true;
  }

  bool register({
    required String name,
    required String email,
    required String password,
    required String confirm,
  }) {
    if (name.trim().isEmpty ||
        !_validEmail(email) ||
        password.length < 6 ||
        password != confirm) {
      return false;
    }
    fullName = name.trim();
    this.email = email.trim();
    signedIn = true;
    notifyListeners();
    return true;
  }

  void signOut() {
    signedIn = false;
    notifyListeners();
  }

  String? saveContact(TrustedContact contact) {
    final isNew = !contacts.any((item) => item.id == contact.id);
    if (isNew && contacts.length >= 3) return t.maxContacts;
    contacts = [
      ...contacts.where((item) => item.id != contact.id),
      contact,
    ];
    notifyListeners();
    return null;
  }

  void removeContact(String id) {
    contacts = contacts.where((item) => item.id != id).toList();
    notifyListeners();
  }

  SosAlert activateSos() {
    final alert = SosAlert(
      id: _uuid.v4(),
      createdAt: DateTime.now(),
      message: distressMessage,
      status: AlertStatus.pending,
      location: location,
      simulated: true,
    );
    alerts = [alert, ...alerts];
    _audit(alert.id, t.activated);
    _audit(alert.id, t.deliveryAttempt);
    notifyListeners();
    return alert;
  }

  void cancelSos() {
    final id = _uuid.v4();
    final alert = SosAlert(
      id: id,
      createdAt: DateTime.now(),
      message: distressMessage,
      status: AlertStatus.cancelled,
      location: location,
      simulated: true,
      cancelled: true,
    );
    alerts = [alert, ...alerts];
    _audit(id, t.cancelledEvent);
    notifyListeners();
  }

  void setLocation(LocationStatus value) {
    location = value;
    notifyListeners();
  }

  void setDistress(String value) {
    distressMessage = value;
    notifyListeners();
  }

  void _audit(String alertId, String label) {
    audit = [
      AuditEvent(
        id: _uuid.v4(),
        alertId: alertId,
        label: label,
        at: DateTime.now(),
      ),
      ...audit,
    ];
  }

  bool _validEmail(String value) =>
      RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim());

  String newId() => _uuid.v4();
}
