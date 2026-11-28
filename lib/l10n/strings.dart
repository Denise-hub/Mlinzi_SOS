import '../models/models.dart';

class S {
  const S(this.lang);
  final AppLang lang;
  bool get isFr => lang == AppLang.fr;

  String get appName => 'Mlinzi SOS';
  String get tagline =>
      isFr ? 'Votre sécurité. Votre cercle de confiance.' : 'Your Safety. Your Trusted Circle.';
  String get welcomeBody => isFr
      ? 'Alertez discrètement vos contacts de confiance lorsque vous ne vous sentez pas en sécurité.'
      : 'Discreetly alert your trusted contacts when you feel unsafe.';
  String get notRescue => isFr
      ? 'Ce prototype ne garantit pas un sauvetage et n’appelle pas la police, une ambulance ou les secours publics.'
      : 'This prototype does not guarantee rescue and does not call police, ambulance, or public emergency services.';
  String get getStarted => isFr ? 'Commencer' : 'Get Started';
  String get signIn => isFr ? 'Connexion' : 'Sign In';
  String get register => isFr ? 'Créer un compte' : 'Create account';
  String get fullName => isFr ? 'Nom complet' : 'Full name';
  String get email => isFr ? 'E-mail' : 'Email';
  String get password => isFr ? 'Mot de passe' : 'Password';
  String get confirmPassword => isFr ? 'Confirmer le mot de passe' : 'Confirm password';
  String get forgot => isFr ? 'Mot de passe oublié ?' : 'Forgot Password?';
  String get haveAccount => isFr ? 'Déjà un compte ? Connexion' : 'Already have an account? Sign In';
  String get noAccount => isFr ? 'Pas de compte ? Inscription' : 'Need an account? Register';
  String get mockAuth => isFr
      ? 'Authentification simulée — aucune donnée n’est envoyée.'
      : 'Mock authentication — nothing is sent to a server.';
  String get forgotMock => isFr
      ? 'Prototype : aucun e-mail réel n’est envoyé.'
      : 'Prototype: no real email is sent.';
  String get greeting => isFr ? 'Bonjour' : 'Hello';
  String get holdSos => isFr ? 'Maintenir pour démarrer un SOS' : 'Press and hold to start an SOS';
  String get contactsSummary => isFr ? 'Contacts de confiance' : 'Trusted contacts';
  String get ofThree => isFr ? 'sur 3 configurés' : 'of 3 configured';
  String get recentAlerts => isFr ? 'Alertes récentes' : 'Recent alerts';
  String get fallback => isFr ? 'Secours manuel' : 'Manual fallback';
  String get fallbackHint => isFr
      ? 'Si le réseau manque : appelez ou envoyez un SMS depuis le téléphone.'
      : 'If the network fails: call or send SMS from the phone.';
  String get call => isFr ? 'Appeler' : 'Call';
  String get message => isFr ? 'Message' : 'Message';
  String get home => isFr ? 'Accueil' : 'Home';
  String get contacts => isFr ? 'Contacts' : 'Contacts';
  String get history => isFr ? 'Journal' : 'History';
  String get settings => isFr ? 'Réglages' : 'Settings';
  String get addContact => isFr ? 'Ajouter' : 'Add';
  String get edit => isFr ? 'Modifier' : 'Edit';
  String get remove => isFr ? 'Retirer' : 'Remove';
  String get name => isFr ? 'Nom' : 'Name';
  String get phone => isFr ? 'Téléphone' : 'Phone';
  String get relation => isFr ? 'Lien' : 'Relationship';
  String get save => isFr ? 'Enregistrer' : 'Save';
  String get cancel => isFr ? 'Annuler' : 'Cancel';
  String get emptyContacts => isFr
      ? 'Aucun contact. Ajoutez jusqu’à trois personnes de confiance.'
      : 'No contacts yet. Add up to three trusted people.';
  String get contactsNote => isFr
      ? 'Ces contacts recevront les notifications simulées du prototype.'
      : 'These contacts are used for prototype alert notifications.';
  String get maxContacts => isFr ? 'Maximum 3 contacts' : 'Maximum 3 contacts';
  String get sosWarning => isFr ? 'Un SOS va être activé' : 'An SOS is about to be activated';
  String get sosIncludes => isFr
      ? 'Seraient joints : l’heure, le message de détresse prédéfini, et la position si l’autorisation est disponible.'
      : 'Would be included: timestamp, predefined distress message, and location if permission is available.';
  String get cancelSos => isFr ? 'Annuler le SOS' : 'Cancel SOS';
  String get alertStatus => isFr ? 'Statut de l’alerte' : 'Alert status';
  String get simulatedNote => isFr
      ? 'Statut simulé : ce n’est pas un SMS ou un message réellement livré.'
      : 'Simulated status: this is not a real SMS or delivered message.';
  String get emptyHistory => isFr ? 'Aucune alerte pour le moment.' : 'No alerts yet.';
  String get profile => isFr ? 'Profil' : 'Profile';
  String get locationInfo => isFr ? 'Position (maquette)' : 'Location (mock)';
  String get alertPrefs => isFr ? 'Préférences d’alerte' : 'Alert preferences';
  String get distressPreview => isFr ? 'Message prédéfini' : 'Predefined distress message';
  String get privacy => isFr ? 'Confidentialité' : 'Privacy';
  String get privacyBody => isFr
      ? 'Cette phase n’accède pas au GPS, aux SMS ni à un serveur. Les données affichées sont locales et fictives. Les enregistrements du prototype seraient limités à 30 jours.'
      : 'This phase does not access GPS, SMS, or a server. Shown data is local and fictional. Prototype records would be kept for 30 days.';
  String get signOut => isFr ? 'Déconnexion' : 'Sign Out';
  String get language => isFr ? 'Langue' : 'Language';
  String get requiredField => isFr ? 'Ce champ est requis' : 'This field is required';
  String get invalidEmail => isFr ? 'E-mail invalide' : 'Enter a valid email';
  String get shortPassword => isFr ? 'Au moins 6 caractères' : 'At least 6 characters';
  String get passwordMismatch => isFr ? 'Les mots de passe ne correspondent pas' : 'Passwords do not match';
  String get mockError => isFr ? 'Vérifiez le formulaire.' : 'Please check the form.';
  String get emptyStateTitle => isFr ? 'Rien ici pour l’instant' : 'Nothing here yet';
  String get loading => isFr ? 'Chargement…' : 'Loading…';
  String get pending => isFr ? 'En attente' : 'Pending';
  String get sent => isFr ? 'Envoyé' : 'Sent';
  String get failed => isFr ? 'Échec' : 'Failed';
  String get acknowledged => isFr ? 'Vu' : 'Acknowledged';
  String get cancelled => isFr ? 'Annulé' : 'Cancelled';
  String get locAvailable => isFr ? 'Disponible' : 'Available';
  String get locDenied => isFr ? 'Autorisation refusée' : 'Permission Denied';
  String get locUnavailable => isFr ? 'Indisponible' : 'Unavailable';
  String get defaultMessage => isFr
      ? 'Mlinzi SOS : je suis en danger. Merci de me contacter. (message prédéfini du prototype)'
      : 'Mlinzi SOS: I am in danger. Please check on me. (prototype predefined message)';
  String get family => isFr ? 'Famille' : 'Family';
  String get friend => isFr ? 'Ami' : 'Friend';
  String get colleague => isFr ? 'Collègue' : 'Colleague';
  String get activated => isFr ? 'Activation' : 'Activation';
  String get cancelledEvent => isFr ? 'Annulation' : 'Cancellation';
  String get deliveryAttempt => isFr ? 'Tentative de livraison (simulée)' : 'Delivery attempt (simulated)';
  String get goHome => isFr ? 'Retour à l’accueil' : 'Back to Home';
  String get viewHistory => isFr ? 'Voir le journal' : 'View history';
  String get settingsHint => isFr
      ? 'Aucune permission réelle n’est demandée dans cette phase.'
      : 'No real device permissions are requested in this phase.';

  String statusLabel(AlertStatus status) => switch (status) {
        AlertStatus.pending => pending,
        AlertStatus.sent => sent,
        AlertStatus.failed => failed,
        AlertStatus.acknowledged => acknowledged,
        AlertStatus.cancelled => cancelled,
      };

  String locationLabel(LocationStatus status) => switch (status) {
        LocationStatus.available => locAvailable,
        LocationStatus.denied => locDenied,
        LocationStatus.unavailable => locUnavailable,
      };
}
