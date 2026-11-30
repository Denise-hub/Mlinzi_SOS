import '../models/models.dart';
import '../services/safety_permissions.dart';

class S {
  const S(this.lang);
  final AppLang lang;
  bool get isFr => lang == AppLang.fr;

  String get appName => 'Mlinzi SOS';
  String get quickActions => isFr ? 'Actions rapides' : 'Quick actions';
  String get journeyCaption => isFr ? 'Suivi jusqu’à l’arrivée' : 'Tracked until you arrive';
  String get contactsCaption => isFr ? 'prévenus en cas d’alerte' : 'alerted in an SOS';
  String get activityCaption => isFr ? 'Alertes et trajets récents' : 'Recent alerts and journeys';
  String get createYour => isFr ? 'Créez votre' : 'Create your';
  String get accountWord => isFr ? 'compte' : 'account';
  String get tagline =>
      isFr ? 'Votre sécurité. Votre cercle de confiance.' : 'Your Safety. Your Trusted Circle.';
  String get welcomeBody => isFr
      ? 'Alertez discrètement vos contacts de confiance lorsque vous ne vous sentez pas en sécurité.'
      : 'Discreetly alert your trusted contacts when you feel unsafe.';
  String get notRescue => isFr
      ? 'Mlinzi prévient vos contacts de confiance. L’application n’appelle pas la police, une ambulance ou les secours publics, et ne garantit pas un sauvetage.'
      : 'Mlinzi notifies your trusted contacts. It does not call the police, an ambulance, or public emergency services, and it does not guarantee rescue.';
  String get getStarted => isFr ? 'Commencer' : 'Get Started';
  String get signIn => isFr ? 'Connexion' : 'Login';
  String get signInTitle => isFr ? 'Connexion' : 'Sign in!';
  String get register => isFr ? 'Créer un compte' : 'Create account';
  String get firstTimeHere => isFr ? 'Première visite ? ' : 'First time here? ';
  String get signUp => isFr ? 'Inscrivez-vous' : 'Sign up';
  String get fullName => isFr ? 'Nom complet' : 'Full name';
  String get email => isFr ? 'E-mail' : 'Email';
  String get password => isFr ? 'Mot de passe' : 'Password';
  String get confirmPassword => isFr ? 'Confirmer le mot de passe' : 'Confirm password';
  String get forgot => isFr ? 'Mot de passe oublié ?' : 'Forgot Password?';
  String get forgotTitle => isFr ? 'Mot de passe oublié' : 'Forgot password';
  String get sendReset => isFr ? 'Envoyer le lien' : 'Send reset link';
  String get forgotBody => isFr
      ? 'Entrez votre e-mail. Nous enverrons un lien de réinitialisation.'
      : 'Enter your email. We will send a reset link.';
  String get haveAccount => isFr ? 'Déjà un compte ? Connexion' : 'Already have an account? Login';
  String get haveAccountLead => isFr ? 'Déjà un compte ? ' : 'Already have an account? ';
  String get noAccount => isFr ? 'Pas de compte ? Inscription' : 'Need an account? Register';
  String get forgotMock => isFr
      ? 'La réinitialisation par e-mail nécessite Firebase et une connexion.'
      : 'Email reset needs Firebase and a connection.';
  String get greeting => isFr ? 'Bonjour' : 'Hello';
  String get holdSos => isFr ? 'Maintenir pour démarrer un SOS' : 'Press and hold to start an SOS';
  String get requestHelp => isFr ? 'Demander de l’aide' : 'Request help';
  String get sosTapHint => isFr
      ? 'Maintenez le bouton SOS enfoncé pour lancer l’alerte. Un appui court ne l’envoie pas.'
      : 'Press and hold the SOS button to start an alert. A short tap will not send it.';
  String get signInLead => isFr
      ? 'Connectez-vous pour joindre votre cercle de confiance.'
      : 'Sign in to reach your trusted circle.';
  String get welcomeLead => isFr
      ? 'Bienvenue. Créez un compte ou connectez-vous pour accéder au SOS.'
      : 'Welcome. Create an account or sign in to reach SOS.';
  String get switchToEnglish => 'English';
  String get switchToFrench => 'Français';
  String get poweredBy => 'Powered by DeniseM.';
  String get guestName => isFr ? 'Utilisateur Mlinzi' : 'Mlinzi User';
  String get localeCode => isFr ? 'fr' : 'en';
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
  String get locationTab => isFr ? 'Position' : 'Location';
  String get emergencyTab => isFr ? 'Urgence' : 'Emergency';
  String get emergencySection => isFr ? 'Urgence' : 'Emergency';
  String get profileTab => isFr ? 'Profil' : 'Profile';
  String get trustedNav => isFr ? 'Contacts de confiance' : 'Trusted Contacts';
  String get editProfile => isFr ? 'Modifier le profil' : 'Edit profile';
  String get changePhoto => isFr ? 'Changer la photo' : 'Change photo';
  String get chooseGallery => isFr ? 'Choisir une photo' : 'Choose a photo';
  String get takePhoto => isFr ? 'Prendre une photo' : 'Take a photo';
  String get removePhoto => isFr ? 'Retirer la photo' : 'Remove photo';
  String get placeLabel => isFr ? 'Lieu enregistré' : 'Saved place';
  String get placeHint => isFr ? 'Quartier, ville' : 'Neighbourhood, city';
  String get saveProfile => isFr ? 'Enregistrer le profil' : 'Save profile';
  String get profileSaved =>
      isFr ? 'Profil mis à jour sur cet appareil.' : 'Profile updated on this device.';
  String get photoFailed =>
      isFr ? 'La photo n’a pas pu être chargée.' : 'The photo could not be loaded.';
  String get yourDetails => isFr ? 'Vos informations' : 'Your details';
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
      ? 'Jusqu’à trois personnes. Elles reçoivent le SMS quand vous activez un SOS ou quand un trajet n’est pas confirmé.'
      : 'Up to three people. They receive the SMS when you activate SOS or a journey is not confirmed.';
  String get maxContacts => isFr ? 'Maximum 3 contacts' : 'Maximum 3 contacts';
  String get sosWarning => isFr ? 'Un SOS va être activé' : 'An SOS is about to be activated';
  String get sosIncludes => isFr
      ? 'Le SMS contiendra votre nom, le message, l’heure et un lien de carte si le GPS répond.'
      : 'The SMS will include your name, the message, the time, and a map link if GPS responds.';
  String get cancelSos => isFr ? 'Annuler le SOS' : 'Cancel SOS';
  String get alertStatus => isFr ? 'Statut de l’alerte' : 'Alert status';
  String get simulatedNote => isFr
      ? '« Envoyé » : le message a été accepté par le réseau. « Reçu » : le téléphone du contact a confirmé la réception.'
      : '“Sent” means the network accepted the message. “Delivered” means the contact’s phone confirmed receipt.';
  String get composerNote => isFr
      ? 'L’application SMS est ouverte avec le message. Mlinzi ne l’a pas envoyé. Appuyez sur envoyer dans cette application.'
      : 'The SMS app is open with the message. Mlinzi did not send it. Press send in that app.';
  String get smsOpened => isFr ? 'Application SMS ouverte' : 'SMS app opened';
  String get emptyHistory => isFr ? 'Aucune alerte pour le moment.' : 'No alerts yet.';
  String get profile => isFr ? 'Profil' : 'Profile';
  String get locationInfo => isFr ? 'GPS' : 'GPS';
  String get alertPrefs => isFr ? 'Préférences d’alerte' : 'Alert preferences';
  String get distressPreview => isFr ? 'Message prédéfini' : 'Predefined distress message';
  String get privacy => isFr ? 'Confidentialité' : 'Privacy';
  String get privacyBody => isFr
      ? 'Le suivi GPS ne fonctionne que pendant un trajet ou une alerte que vous lancez, toujours avec une notification visible. Il s’arrête quand vous confirmez être en sécurité. Les positions détaillées restent sur ce téléphone ; seuls quelques points sont copiés dans votre compte chiffré, visible par vous seul.'
      : 'GPS tracking runs only during a journey or an alert you start, always with a visible notification. It stops when you confirm you are safe. Detailed positions stay on this phone; only a few points are copied to your own encrypted account.';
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
  String get locAvailable => isFr ? 'Position reçue' : 'Position received';
  String get locDenied => isFr ? 'Autorisation refusée' : 'Permission Denied';
  String get locUnavailable => isFr ? 'Indisponible' : 'Unavailable';
  String get defaultMessage => isFr
      ? 'Je suis en danger. Merci de me contacter.'
      : 'I am in danger. Please check on me.';
  String get family => isFr ? 'Famille' : 'Family';
  String get friend => isFr ? 'Ami' : 'Friend';
  String get colleague => isFr ? 'Collègue' : 'Colleague';
  String get activated => isFr ? 'Activation' : 'Activation';

  // ---- Honest multi-channel status (27 Nov 2026) ----
  String get savedOnPhoneEvent => isFr ? 'Alerte enregistrée sur ce téléphone' : 'Alert saved on this phone';
  String gatewaySubmittedEvent(String name) => isFr
      ? 'Passerelle Mlinzi : SMS soumis pour $name'
      : 'Mlinzi gateway: SMS submitted for $name';
  String contactStateLabel(ContactAlertState state) => switch (state) {
        ContactAlertState.saved => isFr ? 'ENREGISTRÉE SUR LE TÉLÉPHONE' : 'LOCALLY SAVED',
        ContactAlertState.queued => isFr ? 'EN ATTENTE' : 'QUEUED',
        ContactAlertState.submitted => isFr ? 'SOUMISE' : 'SUBMITTED',
        ContactAlertState.delivered => isFr ? 'REÇUE' : 'DELIVERED',
        ContactAlertState.failed => isFr ? 'ÉCHEC' : 'FAILED',
        ContactAlertState.stopped => isFr ? 'ARRÊTÉE – NON ENVOYÉE' : 'STOPPED – NOT SENT',
      };
  String alertLabel(SosAlert alert, {required bool endedByUser}) {
    final base = alert.status == AlertStatus.cancelled && endedByUser ? endedTitle : statusLabel(alert.status);
    return alert.simulated ? '$demoTag · $base' : base;
  }
  String get demoTag => isFr ? 'Démo' : 'Demo';
  String get demoModeTitle => isFr ? 'Mode démonstration' : 'Demonstration mode';
  String get demoModeSubtitle => isFr
      ? 'Appareil de test uniquement. Le SOS montre le parcours complet sans envoyer de vrai SMS.'
      : 'Test device only. The SOS shows the full flow without sending any real SMS.';
  String get demoNote => isFr
      ? 'Démonstration : voici à quoi ressemble une alerte remise. Aucun vrai SMS n’a été envoyé.'
      : 'Demonstration: this is how a delivered alert looks. No real SMS was sent.';
  String get demoChannel => isFr ? 'Démo (aucun vrai SMS)' : 'Demo (no real SMS)';
  String get demoEvent => isFr ? 'Mode démonstration : aucun SMS envoyé' : 'Demonstration mode: no SMS sent';
  String countdownDemo(int n) => isFr
      ? 'Démonstration : le parcours d’envoi à ${n > 1 ? 'vos $n contacts' : 'votre contact'} est simulé. Aucun vrai SMS ne sera envoyé.'
      : 'Demonstration: sending to ${n > 1 ? 'your $n contacts' : 'your contact'} is simulated. No real SMS will be sent.';
  String get endedTitle => isFr ? 'Terminée par vous' : 'Ended by you';
  String get endedNothingSentNote => isFr
      ? 'Vous avez terminé cette alerte avant tout envoi. Aucun autre message ne sera envoyé.'
      : 'You ended this alert before any message was sent. No further messages will go out.';
  String savedOnPhoneAt(String time) => isFr
      ? 'Enregistrée sur ce téléphone à $time.'
      : 'Saved on this phone at $time.';
  String get autoRetryNote => isFr
      ? 'Les messages en attente sont renvoyés automatiquement, même lorsque l’application est fermée.'
      : 'Pending messages are retried automatically, even when the app is closed.';
  String get channelSim => isFr
      ? 'SMS depuis ce téléphone'
      : 'SMS from this phone';
  String get channelGateway => isFr
      ? 'Service SMS Mlinzi'
      : 'Mlinzi SMS service';
  String gatewayStateLabel(GatewayState state) => switch (state) {
        GatewayState.queued => isFr ? 'en attente d’envoi' : 'waiting to send',
        GatewayState.sending => isFr ? 'envoi en cours' : 'sending',
        GatewayState.submitted => isFr ? 'envoyé' : 'sent',
        GatewayState.delivered => isFr ? 'reçu' : 'delivered',
        GatewayState.failed => isFr ? 'non envoyé' : 'not sent',
      };
  String? gatewayReason(String? code) => switch (code) {
        null || '' => null,
        'no_internet' => isFr ? 'pas de connexion internet ; nouvel essai automatique' : 'no internet connection; trying again automatically',
        'not_signed_in' => isFr ? 'connectez-vous pour utiliser la passerelle' : 'sign in to use the gateway',
        'firebase_unavailable' => isFr ? 'service en ligne indisponible' : 'online service unavailable',
        'gateway_not_deployed' => isFr ? 'service de messagerie pas encore disponible' : 'messaging service not available yet',
        'gateway_not_configured' => isFr ? 'service de messagerie pas encore disponible' : 'messaging service not available yet',
        'contacts_unavailable' => isFr ? 'contacts momentanément inaccessibles ; nouvel essai' : 'contacts temporarily unavailable; trying again',
        'gateway_unreachable' || 'gateway_timeout' => isFr ? 'service injoignable ; nouvel essai automatique' : 'service unreachable; trying again automatically',
        'rate_limited' => isFr ? 'trop d’alertes, réessai plus tard' : 'too many alerts, retrying later',
        'no_contacts_on_server' => isFr ? 'contacts pas encore synchronisés' : 'contacts not synced yet',
        'invalid_phone_number' => isFr ? 'numéro invalide' : 'invalid number',
        'ended_by_user' => isFr ? 'arrêté : vous avez indiqué être en sécurité' : 'stopped: you marked yourself as safe',
        'sent_by_phone' => isFr ? 'déjà envoyé par le SMS du téléphone' : 'already sent by phone SMS',
        'gateway_no_answer' => isFr ? 'pas de réponse du service ; nouvel essai' : 'no response from the service; trying again',
        'gateway_off' => isFr ? 'passerelle désactivée dans cette version' : 'gateway off in this build',
        'gateway_auth_failed' => isFr ? 'service de messagerie momentanément indisponible' : 'messaging service temporarily unavailable',
        'user_in_blacklist' => isFr
            ? 'non remis : ce numéro n’accepte pas encore les messages du service'
            : 'not delivered: this number does not yet accept messages from the service',
        'do_not_disturb' => isFr ? 'refusé : numéro en « ne pas déranger »' : 'refused: number is on Do Not Disturb',
        'could_not_route' => isFr ? 'aucun réseau trouvé pour ce numéro' : 'no network route for this number',
        'unsupported_number_type' => isFr ? 'type de numéro non pris en charge' : 'number type not supported',
        'invalid_sender_id' => isFr ? 'service de messagerie momentanément indisponible' : 'messaging service temporarily unavailable',
        'risk_hold' => isFr ? 'service de messagerie momentanément indisponible' : 'messaging service temporarily unavailable',
        'rejected_by_gateway' => isFr ? 'refusé par l’opérateur mobile' : 'rejected by the mobile network',
        'gateway_internal_error' || 'gateway_error' => isFr ? 'erreur du service de messagerie' : 'messaging service error',
        'gateway_insufficient_balance' => isFr ? 'service de messagerie momentanément indisponible' : 'messaging service temporarily unavailable',
        'gateway_alert_unknown' => isFr ? 'l’alerte n’est pas encore sur le serveur' : 'the alert is not on the server yet',
        'gateway_alert_ended' => isFr ? 'alerte déjà terminée sur le serveur' : 'alert already ended on the server',
        'emulator_no_sim' => isFr ? 'pas de carte SIM sur cet appareil' : 'no SIM card on this device',
        'permission' => isFr ? 'autorisation SMS manquante' : 'SMS permission missing',
        'no_sim' => isFr ? 'pas de carte SIM prête' : 'no SIM ready',
        _ when code.startsWith('result_') => isFr ? 'refusé par le réseau mobile' : 'refused by the mobile network',
        'cancelled' => isFr ? 'annulé' : 'cancelled',
        'expired' => isFr ? 'abandonné après 48 h' : 'given up after 48 h',
        'attempts_exhausted' => isFr ? 'abandonné après 8 essais' : 'given up after 8 tries',
        _ when code.startsWith('report_') => isFr ? 'non remis par l’opérateur' : 'not delivered by the network',
        _ => isFr ? 'envoi impossible' : 'could not be sent',
      };
  String get emulatorNoSimEvent => isFr
      ? 'Émulateur : SMS du téléphone non utilisé (carte SIM simulée)'
      : 'Emulator: phone SMS not used (simulated SIM)';
  String get emulatorSimLine => isFr
      ? 'SMS du téléphone : non envoyé (émulateur, SIM simulée)'
      : 'Phone SMS: not sent (emulator, simulated SIM)';
  String get emulatorNote => isFr
      ? 'Appareil de test : sans carte SIM, seules les alertes du service SMS Mlinzi peuvent partir.'
      : 'Test device: there is no SIM card, so alerts can only go out through the Mlinzi SMS service.';
  String get simNeedsCreditHint => isFr
      ? 'Les SMS du téléphone échouent souvent sans crédit ni forfait SMS. Utilisez aussi l’appel gratuit au 112 ci-dessous.'
      : 'Phone SMS often fail without airtime or an SMS bundle. You can also use the free 112 call below.';
  String get dialerOpenedNote => isFr
      ? 'Le composeur s’ouvre : appuyez sur Appeler. Mlinzi ne peut pas confirmer que l’appel a abouti.'
      : 'The dialler opens: press Call. Mlinzi cannot confirm that the call connected.';
  String get cancelledEvent => isFr ? 'Annulation' : 'Cancellation';
  String get deliveryAttempt => isFr ? 'SMS remis au téléphone' : 'SMS handed to the phone';
  String get goHome => isFr ? 'Retour à l’accueil' : 'Back to Home';
  String get viewHistory => isFr ? 'Voir le journal' : 'View history';
  String get settingsHint => isFr
      ? 'Le message, le délai de grâce et le rayon d’arrivée sont enregistrés sur cet appareil.'
      : 'The message, grace period, and arrival radius are stored on this device.';
  String get menu => isFr ? 'Menu' : 'Menu';
  String get activity => isFr ? 'Activité' : 'Activity';
  String get help => isFr ? 'Aide' : 'Help';
  String get savedPlace => isFr ? 'Lieu enregistré' : 'Saved place';
  String get gpsUnchecked => isFr ? 'GPS non vérifié' : 'GPS not checked';
  String get checkGps => isFr ? 'Vérifier le GPS' : 'Check GPS';
  String get openMap => isFr ? 'Ouvrir la carte' : 'Open map';
  String get chooseOnMap => isFr ? 'Choisir sur la carte' : 'Choose on the map';
  String get mapTitle => isFr ? 'Choisir un lieu' : 'Choose a location';
  String get mapArea => isFr
      ? 'Recherchez une adresse ou déplacez le repère. Ce choix n’est pas une position GPS en direct.'
      : 'Search an address or move the pin. This choice is not a live GPS position.';
  String get noSavedLocation => isFr ? 'Aucun lieu enregistré' : 'No saved location';
  String get notChosen => isFr ? 'Lieu non choisi' : 'Location not chosen';
  String get manualLocation => isFr ? 'Lieu choisi sur la carte' : 'Location chosen on the map';
  String get savedFromGps => isFr ? 'Enregistré depuis le GPS' : 'Saved from GPS';
  String get useThisLocation => isFr ? 'Utiliser ce lieu' : 'Use this location';
  String get useMyGps => isFr ? 'Utiliser ma position GPS' : 'Use my GPS location';
  String get searchPlaces => isFr ? 'Rechercher une adresse' : 'Search an address';
  String get mapLayer => isFr ? 'Carte' : 'Map';
  String get satelliteLayer => isFr ? 'Satellite' : 'Satellite';
  String get movePin => isFr
      ? 'Déplacez la carte pour placer le repère. Rien n’est enregistré avant confirmation.'
      : 'Move the map to place the pin. Nothing is saved until you confirm.';
  String get searchFailed => isFr
      ? 'La recherche est indisponible pour le moment.'
      : 'Search is unavailable right now.';
  String get noSearchResults => isFr ? 'Aucun lieu correspondant.' : 'No matching places.';
  String get locationSaved => isFr ? 'Lieu enregistré sur cet appareil.' : 'Location saved on this device.';
  String get selectedPin => isFr ? 'Repère choisi · pas une position en direct' : 'Selected pin · not a live position';
  String get liveCandidate => isFr
      ? 'Position GPS reçue · confirmez pour l’enregistrer'
      : 'GPS position received · confirm to save it';
  String get gpsDeniedBody => isFr
      ? 'L’autorisation de localisation est refusée. Aucun point n’est affiché à votre place.'
      : 'Location permission is denied. No pin is shown in your place.';
  String get gpsUnavailableBody => isFr
      ? 'Le GPS est indisponible. Aucune position fictive n’est affichée comme un suivi en direct.'
      : 'GPS is unavailable. No fixed position is shown as live tracking.';
  String get gpsFixBody => isFr
      ? 'Position fournie par l’appareil. Le suivi continu ne démarre que si vous lancez un trajet.'
      : 'Position reported by the device. Continuous tracking starts only if you begin a journey.';
  String get allowLocation => isFr ? 'Autoriser la localisation' : 'Allow location';
  String get startJourney => isFr ? 'Commencer un trajet' : 'Start journey';
  String get destination => isFr ? 'Destination' : 'Destination';
  String get duration => isFr ? 'Durée' : 'Duration';
  String get arrivalTime => isFr ? 'Heure d’arrivée' : 'Arrival time';
  String get minutesShort => isFr ? 'min' : 'min';
  String get previewMinute => isFr ? '1 min · aperçu' : '1 min · preview';
  String get beginPreview => isFr ? 'Commencer le trajet' : 'Start journey';
  String get journeyPreview => isFr
      ? 'Le suivi reste actif si vous verrouillez l’écran. Il s’arrête quand vous confirmez être en sécurité.'
      : 'Tracking stays on if you lock the screen. It stops when you confirm you are safe.';
  String get arrivedAction => isFr ? 'Je suis arrivé' : 'I have arrived';
  String get arrivedStatus => isFr ? 'Arrivée confirmée' : 'Arrival confirmed';
  String get dueSoon => isFr ? 'L’heure d’arrivée approche' : 'Arrival time is close';
  String get overdue => isFr ? 'Arrivée non confirmée' : 'Arrival not confirmed';
  String get journeyActive => isFr ? 'Trajet en cours' : 'Journey in progress';
  String get alertContacts => isFr ? 'Prévenir les contacts' : 'Alert trusted contacts';
  String get alertNotSent => isFr
      ? 'Les contacts seront prévenus par SMS si vous confirmez.'
      : 'Trusted contacts will be notified by SMS if you confirm.';
  String get alertPreviewTitle => isFr ? 'SMS remis au téléphone' : 'SMS handed to the phone';
  String get example => isFr ? 'Exemple' : 'Example';
  String get thisSession => isFr ? 'Cette session' : 'This session';
  String get emptySession => isFr
      ? 'Aucun trajet ni SOS enregistré sur cet appareil.'
      : 'No journey or SOS stored on this device.';
  String get sampleSosTitle => isFr ? 'SOS · exemple' : 'SOS · example';
  String get sampleSosWhen => isFr ? '28/10/2026 · 19:12' : '28/10/2026 · 19:12';
  String get sampleJourneyTitle => isFr ? 'Himbi → Birere · exemple' : 'Himbi → Birere · example';
  String get sampleJourneyWhen => isFr ? '27/10/2026 · 08:40' : '27/10/2026 · 08:40';
  String get addTrusted => isFr ? 'Ajouter un contact de confiance' : 'Add a trusted contact';
  String get helpBody => isFr
      ? 'Maintenez le bouton SOS deux secondes, puis vous avez cinq secondes pour annuler. Un appui court n’envoie rien.\n\nÀ la fin du compte à rebours, Mlinzi lit votre position GPS et envoie un SMS à chaque contact de confiance par le réseau mobile, même sans internet. Ensuite, une nouvelle position est envoyée toutes les 5 minutes si vous bougez (15 minutes sinon), pendant 2 heures au maximum, jusqu’à ce que vous indiquiez être en sécurité.\n\n« Envoyé » veut dire que le téléphone a accepté le message ; « Remis » arrive quand l’opérateur le confirme.\n\nUn trajet suit votre déplacement en direct sur la carte, seulement après votre accord, avec une notification permanente. À l’heure prévue, Mlinzi demande si vous êtes en sécurité. Sans réponse avant la fin du délai de grâce, vos contacts reçoivent un SMS avec votre dernière position, même si l’application est fermée.\n\nMlinzi n’appelle pas la police ni une ambulance.'
      : 'Hold the SOS button for two seconds, then you have five seconds to cancel. A short tap sends nothing.\n\nWhen the countdown ends, Mlinzi reads your GPS position and sends an SMS to each trusted contact over the mobile network, even without internet. After that, a fresh location is sent every 5 minutes while you move (every 15 minutes otherwise), for up to 2 hours, until you say you are safe.\n\n“Sent” means the phone accepted the message; “Delivered” appears when the carrier confirms it.\n\nA journey shows your movement live on the map, only after you agree, with a persistent notification. At the expected time, Mlinzi asks if you are safe. If you do not answer before the grace period ends, your contacts receive an SMS with your last location, even if the app is closed.\n\nMlinzi does not call the police or an ambulance.';
  String get logOutConfirm => isFr ? 'Fermer la session sur cet appareil ?' : 'Sign out on this device?';
  String get expectedAt => isFr ? 'Arrivée prévue' : 'Expected arrival';
  String get devicePosition => isFr ? 'Position de l’appareil' : 'Device position';
  String get chooseDestination => isFr ? 'Choisir une destination' : 'Choose a destination';
  String get registerNeedsInternet => isFr
      ? 'Un nouveau compte Firebase a besoin d’internet. La création n’est pas disponible hors ligne.'
      : 'A new Firebase account needs internet. Registration is not available offline.';
  String get signInNeedsInternet => isFr
      ? 'La connexion nécessite internet. Une session déjà ouverte sur cet appareil reste ouverte hors ligne.'
      : 'Sign-in needs internet. A session already open on this device stays open offline.';
  String get wrongPassword => isFr ? 'E-mail ou mot de passe incorrect.' : 'Incorrect email or password.';
  String get authUnavailable => isFr
      ? 'L’authentification Firebase n’est pas disponible sur cette installation.'
      : 'Firebase authentication is not available in this installation.';
  String get emailInUse => isFr
      ? 'Un compte existe déjà avec cet e-mail.'
      : 'An account already exists with this email.';
  String get tooManyAttempts => isFr
      ? 'Trop de tentatives. Réessayez plus tard.'
      : 'Too many attempts. Try again later.';
  String get authFailed => isFr
      ? 'L’authentification a échoué. Réessayez.'
      : 'Authentication failed. Try again.';
  String get resetSent => isFr
      ? 'Si ce compte existe, un e-mail de réinitialisation a été envoyé.'
      : 'If this account exists, a reset email has been sent.';
  String get trackingConsentRequired => isFr
      ? 'Le suivi ne démarre qu’avec votre accord.'
      : 'Tracking starts only with your consent.';
  String get journeyAlreadyActive => isFr
      ? 'Un trajet est déjà en cours.'
      : 'A journey is already in progress.';
  /// Failed alert that went through the Mlinzi server: says why, and that nothing was sent.
  String gatewayFailedNote(String? reason) => isFr
      ? 'Votre alerte n’a pas pu être envoyée${reason == null ? '' : ' ($reason)'}. Elle reste enregistrée sur ce téléphone.'
      : 'Your alert could not be sent${reason == null ? '' : ' ($reason)'}. It remains saved on this phone.';
  String get noContactsSms => isFr
      ? 'Aucun contact de confiance enregistré. L’alerte est conservée, mais aucun message n’a été envoyé.'
      : 'No trusted contacts are saved. The alert is stored, but no message was sent.';
  String countdownDirect(int n) => isFr
      ? 'Sans annulation, le SMS part automatiquement vers ${n > 1 ? 'vos $n contacts' : 'votre contact'} avec votre position (crédit ou forfait SMS requis ; sinon un « Rappelle-moi » gratuit est tenté).'
      : 'Unless you cancel, the SMS is sent automatically to ${n > 1 ? 'your $n contacts' : 'your contact'} with your location (needs airtime or an SMS bundle; otherwise a free “Please Call Me” is tried).';
  /// Countdown text when the build sends through the Mlinzi server first.
  String countdownGateway(int n, {required bool emulator}) {
    final who = isFr ? (n > 1 ? 'vos $n contacts' : 'votre contact') : (n > 1 ? 'your $n contacts' : 'your contact');
    final simPart = emulator
        ? (isFr ? ' Appareil de test : pas de SMS depuis ce téléphone.' : ' Test device: SMS from this phone is unavailable.')
        : (isFr
            ? ' Si l’envoi en ligne échoue, l’alerte part par SMS depuis ce téléphone (tarif SMS habituel).'
            : ' If online sending fails, the alert is sent by SMS from this phone (standard SMS rates apply).');
    return isFr
        ? 'Sans annulation, votre alerte et votre position seront envoyées à $who.$simPart'
        : 'Unless you cancel, your alert and location will be sent to $who.$simPart';
  }
  String get countdownNoContacts => isFr
      ? 'Aucun contact de confiance : l’alerte sera enregistrée mais aucun SMS ne peut partir. Ajoutez un contact.'
      : 'No trusted contacts: the alert will be saved but no SMS can be sent. Add a contact.';
  String get countdownLead => isFr
      ? 'Autorisez les SMS pour que l’alerte parte toute seule. Sinon, l’application SMS s’ouvrira et il faudra appuyer sur Envoyer.'
      : 'Allow SMS so the alert sends itself. Otherwise the SMS app opens and you will have to press Send.';
  String get activityLead => isFr
      ? 'Vos alertes et trajets, enregistrés sur ce téléphone.'
      : 'Your alerts and journeys, stored on this phone.';
  String get safeEnd => isFr ? 'Je suis en sécurité. Terminer le trajet' : 'I am safe. End journey';
  String get needHelp => isFr ? 'J’ai besoin d’aide' : 'I need help';
  String get arrivedQuestion => isFr ? 'Êtes-vous arrivé en sécurité ?' : 'Have you arrived safely?';
  String get yesSafe => isFr ? 'Oui, je suis en sécurité' : 'Yes, I am safe';
  String get travelledLabel => isFr ? 'Distance parcourue' : 'Distance travelled';
  String get expectedDistance => isFr ? 'Distance prévue' : 'Expected distance';
  String get remainingEstimate => isFr ? 'Reste estimé' : 'Estimated remaining';
  String get straightLine => isFr ? 'À vol d’oiseau' : 'Straight-line';
  String get kmUnit => 'km';
  String get manualSource => isFr ? 'saisie' : 'entered';
  String get routeSource => isFr ? 'itinéraire estimé' : 'estimated route';
  String get onlineLabel => isFr ? 'En ligne' : 'Online';
  String get offlineLabel => isFr ? 'Hors ligne' : 'Offline';
  String get graceLabel => isFr ? 'Délai avant d’alerter les contacts' : 'Grace period before alerting contacts';
  String get radiusLabel => isFr ? 'Rayon d’arrivée' : 'Arrival radius';
  String get distressEdit => isFr ? 'Message de détresse' : 'Distress message';
  String get estimateRoute => isFr ? 'Estimer l’itinéraire' : 'Estimate the route';
  String get routeEstimated => isFr ? 'Distance et durée estimées. Vous pouvez les corriger.' : 'Estimated distance and duration. You can correct them.';
  String get routeUnavailable => isFr
      ? 'Itinéraire indisponible. Saisissez la distance et la durée.'
      : 'Route unavailable. Enter the distance and the duration.';
  String get purpose => isFr ? 'Motif du trajet' : 'Journey purpose';
  String get distanceKm => isFr ? 'Distance prévue (km)' : 'Expected distance (km)';
  String get durationMinutes => isFr ? 'Durée prévue (minutes)' : 'Expected duration (minutes)';
  String get consentTracking => isFr
      ? 'J’accepte le suivi GPS pendant ce trajet, y compris écran verrouillé, jusqu’à ma confirmation.'
      : 'I agree to GPS tracking during this journey, including with the screen locked, until I confirm.';
  String get startFromGps => isFr ? 'Départ : position GPS si elle est disponible' : 'Start: GPS position when it is available';
  String get customDestination => isFr ? 'Autre destination' : 'Other destination';
  String get activeJourney => isFr ? 'Trajet en cours' : 'Journey in progress';
  String get escalatedHome => isFr
      ? 'Contacts prévenus · confirmez que vous allez bien'
      : 'Contacts alerted · confirm you are safe';
  String get resumeJourney => isFr ? 'Reprendre le trajet' : 'Resume journey';
  String get emailVerifyNote => isFr
      ? 'Un e-mail de vérification a été envoyé. Le SOS fonctionne aussi avant la vérification.'
      : 'A verification email was sent. SOS still works before you verify.';
  String get deliveryPending => isFr ? 'Envoi en cours… en attente du réseau' : 'Sending… waiting for the network';
  String get deliverySubmitted => isFr ? 'Envoyé · accepté par le réseau mobile' : 'Sent · accepted by the mobile network';
  String get deliveryDelivered => isFr ? 'Remis · reçu sur le téléphone du contact' : 'Delivered · received on the contact’s phone';
  String get deliveryFailed => isFr ? 'Échec d’envoi' : 'Send failed';
  String get deliveryUnknown => isFr ? 'Livraison non confirmée' : 'Delivery not confirmed';
  String get deliveryNotDelivered => isFr ? 'Envoyé mais non remis' : 'Sent but not delivered';
  String retryEvent(String name, int attempt) => isFr
      ? 'Nouvel essai d’envoi à $name (tentative $attempt)'
      : 'Retrying SMS to $name (attempt $attempt)';
  String networkAcceptedEvent(String name) => isFr
      ? 'SMS pour $name accepté par le réseau'
      : 'SMS to $name accepted by the network';
  String deliveredEvent(String name) => isFr
      ? 'SMS remis sur le téléphone de $name'
      : 'SMS delivered to $name’s phone';
  String get noSimReason => isFr ? 'aucune carte SIM active' : 'no active SIM card';
  String get noServiceReason => isFr ? 'pas de réseau mobile' : 'no mobile signal';
  String get radioOffReason => isFr ? 'mode avion ou réseau désactivé' : 'airplane mode or radio off';
  String get genericFailReason => isFr
      ? 'refusé par l’opérateur (crédit/forfait SMS, numéro ou SIM)'
      : 'refused by the carrier (SMS credit/bundle, number or SIM)';
  String get noAnswerReason => isFr ? 'aucune réponse du réseau' : 'no answer from the network';
  String callBackSentEvent(String name) => isFr
      ? '« Rappelle-moi » gratuit envoyé à $name'
      : 'Free “Please Call Me” sent to $name';
  String callBackFailedEvent(String name) => isFr
      ? '« Rappelle-moi » gratuit impossible pour $name'
      : 'Free “Please Call Me” could not be sent to $name';
  String get callBackTrying => isFr ? 'Envoi d’un « Rappelle-moi » gratuit…' : 'Sending a free “Please Call Me”…';
  String get callBackSent => isFr
      ? '« Rappelle-moi » gratuit envoyé (sans position)'
      : 'Free “Please Call Me” sent (no location)';
  String get callBackFailed => isFr ? '« Rappelle-moi » gratuit non envoyé' : 'Free “Please Call Me” not sent';
  String get callBackUnsupported => isFr
      ? 'Pas de « Rappelle-moi » gratuit pour ce réseau ou ce contact'
      : 'No free “Please Call Me” code for this network or contact';
  String get freeCallsTitle => isFr ? 'Appels d’urgence gratuits' : 'Free emergency calls';
  String get freeCallsBodyGeneric => isFr
      ? 'Les SMS de votre SIM demandent du crédit ou un forfait SMS. Les numéros d’urgence s’appellent sans crédit.'
      : 'SMS from your SIM needs airtime or an SMS bundle. Emergency numbers can be called without credit.';
  String get freeCallsBody => isFr
      ? 'Les SMS de votre SIM demandent du crédit ou un forfait SMS. Ces numéros sont gratuits, même sans crédit.'
      : 'SMS from your SIM needs airtime or an SMS bundle. These numbers are free, even with no credit.';
  String get callPolice => isFr ? 'Police / urgence · 999' : 'Police / emergency · 999';
  String get call112 => isFr ? 'Urgence · 112' : 'Emergency · 112';
  String get callMedical => isFr ? 'Urgence médicale · 922' : 'Medical emergency · 922';
  String get deliveryOpened => isFr
      ? 'Application SMS ouverte, envoi non confirmé'
      : 'SMS app opened, sending not confirmed';
  String get escalated => isFr ? 'Contacts prévenus' : 'Contacts notified';
  String get notAMeasurement => isFr
      ? 'Estimation, pas une mesure GPS.'
      : 'An estimate, not a GPS measurement.';
  String get mapOffline => isFr
      ? 'Carte indisponible sans internet. Le GPS et le SMS continuent.'
      : 'The map needs internet. GPS and SMS continue.';
  String get minutesUnit => isFr ? 'min' : 'min';
  String get phoneInvalid => isFr
      ? 'Ce numéro ne correspond pas au pays choisi. Pour le Kenya, écrivez 7XX XXX XXX.'
      : 'This number does not match the selected country. For Kenya, enter 7XX XXX XXX.';
  String get duplicatePhone =>
      isFr ? 'Ce numéro est déjà enregistré.' : 'This number is already saved.';
  String get phoneCountry => isFr ? 'Pays' : 'Country';
  String get phoneHint => isFr ? 'Numéro mobile' : 'Mobile number';
  String get noSmsApp => isFr
      ? 'Aucune application SMS n’est disponible sur cet appareil.'
      : 'No SMS app is available on this device.';
  String get permissionSms => isFr
      ? 'L’envoi de SMS est refusé. L’alerte est enregistrée. Aucun message n’est parti.'
      : 'SMS permission was denied. The alert is saved. No message was sent.';

  String statusLabel(AlertStatus status) => switch (status) {
        AlertStatus.pending => pending,
        AlertStatus.sent => sent,
        AlertStatus.failed => failed,
        AlertStatus.acknowledged => acknowledged,
        AlertStatus.cancelled => cancelled,
        AlertStatus.composed => smsOpened,
      };

  String locationLabel(LocationStatus status) => switch (status) {
        LocationStatus.available => locAvailable,
        LocationStatus.denied => locDenied,
        LocationStatus.unavailable => locUnavailable,
      };

  String journeyStatusLabel(JourneyStatus status) => switch (status) {
        JourneyStatus.active => journeyActive,
        JourneyStatus.dueSoon => dueSoon,
        JourneyStatus.safetyCheck => arrivedQuestion,
        JourneyStatus.overdue => overdue,
        JourneyStatus.escalated => escalated,
        JourneyStatus.arrived => arrivedStatus,
      };

  String deliveryLabel(DeliveryState state) => switch (state) {
        DeliveryState.pending => deliveryPending,
        DeliveryState.submitted => deliverySubmitted,
        DeliveryState.failed => deliveryFailed,
        DeliveryState.delivered => deliveryDelivered,
        DeliveryState.unknown => deliveryUnknown,
        DeliveryState.opened => deliveryOpened,
      };

  // ---- Theme ----
  String get appearance => isFr ? 'Apparence' : 'Appearance';
  String get themeLight => isFr ? 'Clair' : 'Light';
  String get themeDark => isFr ? 'Sombre' : 'Dark';
  String get themeSystem => isFr ? 'Système' : 'System';
  String get themeHint => isFr
      ? '« Système » suit le réglage du téléphone. Votre choix est enregistré.'
      : '“System” follows the phone setting. Your choice is saved.';

  // ---- Contacts ----
  String get searchCountry => isFr ? 'Rechercher un pays ou un indicatif' : 'Search a country or dial code';
  String get exampleLabel => isFr ? 'Exemple :' : 'Example:';
  String get editContact => isFr ? 'Modifier le contact' : 'Edit contact';
  String get contactSaved => isFr ? 'Contact enregistré.' : 'Contact saved.';
  String removeContactBody(String name) => isFr
      ? '$name ne recevra plus vos alertes.'
      : '$name will no longer receive your alerts.';
  String phoneInvalidFor(String country, List<int> lengths) {
    final digits = lengths.length == 1 ? '${lengths.first}' : '${lengths.first}–${lengths.last}';
    return isFr
        ? 'Numéro invalide pour $country : $digits chiffres attendus après l’indicatif.'
        : 'Invalid number for $country: $digits digits expected after the dial code.';
  }
  String get smsPermissionNeeded => isFr
      ? 'Sans l’autorisation SMS, l’alerte ouvrira l’application SMS et vous devrez appuyer sur Envoyer.'
      : 'Without SMS permission, an alert opens the SMS app and you will have to press Send.';

  // ---- SOS / emergency ----
  String get sendingAlert => isFr ? 'Envoi de l’alerte…' : 'Sending the alert…';
  String get alertMessageTitle => isFr ? 'Message d’alerte' : 'Alert message';
  String get savedLocallyTitle => isFr ? 'Enregistrée sur ce téléphone' : 'Saved on this phone';
  String get sendingToServerTitle => isFr
      ? 'Envoi en cours'
      : 'Sending';

  /// Pending, and the phone really handed at least one SMS to Android.
  String get pendingNote => isFr
      ? 'Le téléphone a remis le SMS à Android. Le statut se met à jour dès que le réseau répond.'
      : 'The phone handed the SMS to Android. The status updates as soon as the network answers.';

  /// Pending, a call to the Mlinzi server is in progress.
  String get gatewaySendingNote => isFr
      ? 'Envoi de votre alerte en cours…'
      : 'Sending your alert…';

  /// Pending, nothing has left the phone: only saved locally.
  String waitingNote({String? reason, required bool gateway, required bool emulator}) {
    final why = gatewayReason(reason);
    final head = isFr ? 'Votre alerte n’a pas encore été envoyée.' : 'Your alert has not been sent yet.';
    final server = !gateway
        ? ''
        : (isFr
            ? ' Nous réessayons automatiquement${why == null ? '' : ' ($why)'}.'
            : ' We are retrying automatically${why == null ? '' : ' ($why)'}.');
    final retry = reason == 'gateway_not_deployed'
        ? (isFr ? ' Nouvel essai automatique toutes les 15 min.' : ' It is tried again automatically every 15 min.')
        : '';
    final emu = emulator
        ? (isFr ? ' Appareil de test : pas de SMS depuis ce téléphone.' : ' Test device: SMS from this phone is unavailable.')
        : '';
    return '$head$server$retry$emu';
  }
  String get cancelledNote => isFr
      ? 'Alerte annulée pendant le compte à rebours. Aucun message n’a été envoyé.'
      : 'Alert cancelled during the countdown. No message was sent.';
  String get retrySending => isFr ? 'Renvoyer aux contacts non joints' : 'Resend to contacts not reached';
  String get sendFailedReason => isFr ? 'pas de réseau mobile ou de carte SIM' : 'no mobile network or SIM';
  String get radioFailedReason => isFr ? 'refusé par le réseau' : 'rejected by the network';
  String get notDeliveredReason => isFr ? 'non remis' : 'not delivered';
  String get liveSharingTitle => isFr ? 'Partage de position en direct' : 'Live location sharing';
  String liveSharingBody(FollowUpResult? last, String Function(DateTime) clock) {
    final head = isFr
        ? 'Une nouvelle position part toutes les 5 min si vous bougez (15 min à l’arrêt).'
        : 'A fresh location goes out every 5 min while you move (15 min when still).';
    if (last == null) return '$head ${isFr ? 'Aucune mise à jour pour l’instant.' : 'No update yet.'}';
    return isFr
        ? '$head Dernière (n°${last.seq}, ${clock(last.at)}) : ${followUpCounts(last)}.'
        : '$head Last (#${last.seq}, ${clock(last.at)}): ${followUpCounts(last)}.';
  }

  /// Per-route counts of one follow-up, never claiming more than happened.
  String followUpCounts(FollowUpResult r) {
    final parts = <String>[
      if (r.gateway > 0) isFr ? 'envoyée par le service SMS Mlinzi à ${r.gateway}' : 'sent through the Mlinzi SMS service to ${r.gateway}',
      if (r.sim > 0) isFr ? 'SMS en cours d’envoi depuis ce téléphone à ${r.sim}' : 'SMS from this phone on its way to ${r.sim}',
      if (r.composerOpened) isFr ? 'application SMS ouverte' : 'SMS app opened',
      if (r.notSent > 0 && !r.composerOpened) isFr ? 'non envoyée à ${r.notSent}' : 'not sent to ${r.notSent}',
    ];
    final why = <String>[
      if (r.notSent > 0 && gatewayReason(r.reason) != null) gatewayReason(r.reason)!,
      if (r.emulator && r.reason != 'emulator_no_sim') isFr ? 'appareil de test : pas de SMS depuis ce téléphone' : 'test device: no SMS from this phone',
    ];
    final text = parts.isEmpty ? (isFr ? 'rien envoyé' : 'nothing sent') : parts.join(' · ');
    return why.isEmpty ? text : '$text (${why.join(' · ')})';
  }

  String followUpEvent(FollowUpResult r) {
    final what = r.kind == 'safe'
        ? (isFr ? 'Message « en sécurité »' : '“I am safe” message')
        : (isFr ? 'Mise à jour de position n°${r.seq}' : 'Location update #${r.seq}');
    return '$what${isFr ? ' : ' : ': '}${followUpCounts(r)}';
  }
  String get closeAlertSilently => isFr ? 'Clore cette alerte (aucun message)' : 'Close this alert (sends nothing)';
  String get closeAlertBody => isFr
      ? 'Rien n’a été envoyé pour cette alerte. La clore l’arrête définitivement, sans message à vos contacts, et termine son trajet.'
      : 'Nothing was sent for this alert. Closing it stops it for good, with no message to your contacts, and ends its journey.';
  String get closeAlertConfirm => isFr ? 'Clore' : 'Close';
  String get alertClosed => isFr ? 'Alerte close. Aucun message envoyé.' : 'Alert closed. No message was sent.';
  String get imSafeEnd => isFr ? 'Je suis en sécurité – terminer l’alerte' : 'I am safe – end the alert';
  String get endEmergencyTitle => isFr ? 'Terminer l’alerte ?' : 'End the alert?';
  String get endEmergencyBody => isFr
      ? 'Le partage de position s’arrête. Voulez-vous rassurer vos contacts par SMS ?'
      : 'Location sharing stops. Do you want to reassure your contacts by SMS?';
  String get endAndNotify => isFr ? 'Terminer et prévenir' : 'End and notify';
  String get endSilently => isFr ? 'Terminer sans message' : 'End without a message';
  String get emergencyEnded => isFr ? 'Alerte terminée. Le partage de position est arrêté.' : 'Alert ended. Location sharing has stopped.';
  String get emergencyEndedEvent => isFr ? 'Alerte terminée par l’utilisateur' : 'Alert ended by the user';
  String get emergencyExpiredEvent => isFr ? 'Partage arrêté après 2 heures' : 'Sharing stopped after 2 hours';
  String locationSharedEvent(int count) => isFr ? 'Position partagée ($count contact(s))' : 'Location shared ($count contact(s))';
  String someFailedEvent(int count) => isFr ? '$count contact(s) non joint(s)' : '$count contact(s) not reached';
  String get emergencyLiveTitle => isFr ? 'Alerte en cours' : 'Alert in progress';
  String get emergencyLiveBody => isFr ? 'Position partagée avec vos contacts' : 'Location shared with your contacts';
  String get trackingTitle => 'Mlinzi SOS';
  String get journeyTrackingText => isFr
      ? 'Trajet suivi en direct. Le suivi s’arrête quand vous confirmez votre arrivée.'
      : 'Journey tracked live. Tracking stops when you confirm arrival.';
  String get emergencyTrackingText => isFr
      ? 'Alerte active : votre position est partagée avec vos contacts.'
      : 'Alert active: your location is shared with your contacts.';

  // ---- Journey ----
  String get searchDestination => isFr ? 'Rechercher une adresse, un lieu, une ville' : 'Search an address, place or city';
  String get noPlacesFound => isFr ? 'Aucun lieu trouvé. Essayez avec la ville ou le pays.' : 'No place found. Try adding the city or country.';
  String get searchOffline => isFr
      ? 'Pas d’internet : saisissez simplement le nom du lieu. Le suivi et les SMS fonctionnent quand même.'
      : 'No internet: just type the place name. Tracking and SMS still work.';
  String get routeNeedsGps => isFr ? 'Activez la localisation pour estimer l’itinéraire.' : 'Turn on location to estimate the route.';
  String get drivingTime => isFr ? 'En voiture' : 'By car';
  String get checkInAfter => isFr ? 'Me demander si je suis arrivé après' : 'Check on me after';
  String graceExplained(int minutes) => isFr
      ? 'Si vous ne confirmez pas votre arrivée, vos contacts reçoivent un SMS $minutes min après l’heure prévue.'
      : 'If you do not confirm arrival, your contacts get an SMS $minutes min after the expected time.';
  String get destinationRequired => isFr ? 'Choisissez ou saisissez une destination.' : 'Choose or type a destination.';
  String get journeyNeedsContacts => isFr
      ? 'Ajoutez au moins un contact de confiance : c’est lui qui sera prévenu si vous n’arrivez pas.'
      : 'Add at least one trusted contact: they are the one alerted if you do not arrive.';
  String get liveEtaLabel => isFr ? 'Arrivée estimée' : 'Live ETA';
  String get checkInAt => isFr ? 'Contrôle à' : 'Check-in at';
  String get remainingRoute => isFr ? 'Reste (route)' : 'Left (road)';
  String get speedLabel => isFr ? 'Vitesse' : 'Speed';
  String get onTrack => isFr ? 'Trajet en cours · dans les temps' : 'On the way · on time';
  String get runningLate => isFr ? 'Trajet en cours · en retard sur l’heure prévue' : 'On the way · behind schedule';
  String get liveTracking => isFr ? 'Suivi en direct' : 'Live tracking';
  String get offlineTracking => isFr ? 'Suivi GPS hors ligne' : 'GPS tracking offline';
  String get updatingRoute => isFr ? 'Mise à jour de l’itinéraire…' : 'Updating route…';
  String get recenter => isFr ? 'Recentrer' : 'Recenter';
  String get waitingForGps => isFr ? 'En attente du signal GPS…' : 'Waiting for a GPS signal…';
  String checkInSoon(Duration left) {
    final minutes = left.inMinutes.clamp(0, 999);
    return isFr ? 'Contrôle de sécurité dans $minutes min.' : 'Safety check in $minutes min.';
  }
  String escalationIn(Duration left) {
    if (left.isNegative) {
      return isFr ? 'Le délai est écoulé : vos contacts sont prévenus.' : 'Time is up: your contacts are being alerted.';
    }
    final minutes = left.inMinutes;
    final seconds = left.inSeconds % 60;
    final clock = '$minutes:${seconds.toString().padLeft(2, '0')}';
    return isFr
        ? 'Sans réponse, vos contacts reçoivent un SMS dans $clock.'
        : 'Without an answer, your contacts get an SMS in $clock.';
  }
  String get escalatedBody => isFr
      ? 'Vos contacts ont reçu un SMS avec votre dernière position. Confirmez votre arrivée dès que possible.'
      : 'Your contacts received an SMS with your last location. Confirm your arrival as soon as you can.';
  String get arrivedSaved => isFr ? 'Arrivée confirmée. Le suivi est arrêté.' : 'Arrival confirmed. Tracking has stopped.';
  String journeyExtended(int minutes) => isFr ? 'Heure prévue repoussée de $minutes min.' : 'Expected time moved by $minutes min.';
  String journeyExtendedEvent(int minutes) => isFr ? 'Trajet prolongé de $minutes min' : 'Journey extended by $minutes min';
  String get journeyFooter => isFr
      ? 'Le suivi continue écran verrouillé. Même si l’application est fermée, le SMS de contrôle part automatiquement (quelques minutes de retard possibles sans l’autorisation « alarmes exactes »).'
      : 'Tracking continues with the screen locked. Even if the app is closed, the check-in SMS still goes out (it can be a few minutes late without the “exact alarms” permission).';

  // ---- Settings: readiness & privacy ----
  String get safetyReadiness => isFr ? 'Prêt pour une urgence' : 'Emergency readiness';
  String get allow => isFr ? 'Autoriser' : 'Allow';
  String get openSettings => isFr ? 'Réglages' : 'Settings';
  String needTitle(SafetyNeed need) => switch (need) {
        SafetyNeed.sms => isFr ? 'Envoi de SMS' : 'Send SMS',
        SafetyNeed.location => isFr ? 'Localisation' : 'Location',
        SafetyNeed.backgroundLocation => isFr ? 'Localisation en arrière-plan' : 'Background location',
        SafetyNeed.notifications => isFr ? 'Notifications' : 'Notifications',
        SafetyNeed.exactAlarm => isFr ? 'Alarmes exactes' : 'Exact alarms',
        SafetyNeed.battery => isFr ? 'Sans restriction de batterie' : 'No battery restriction',
      };
  String needBody(SafetyNeed need) => switch (need) {
        SafetyNeed.sms => isFr ? 'Pour que le SOS parte sans appuyer sur Envoyer.' : 'So an SOS leaves without pressing Send.',
        SafetyNeed.location => isFr ? 'Pour joindre un lien de carte à vos alertes.' : 'To add a map link to your alerts.',
        SafetyNeed.backgroundLocation => isFr ? 'Pour suivre un trajet écran verrouillé (« Toujours autoriser »).' : 'To track a journey with the screen locked (“Allow all the time”).',
        SafetyNeed.notifications => isFr ? 'Pour le contrôle d’arrivée et le suivi visible.' : 'For the arrival check and the visible tracker.',
        SafetyNeed.exactAlarm => isFr ? 'Pour que le contrôle de sécurité soit à l’heure.' : 'So the safety check fires on time.',
        SafetyNeed.battery => isFr ? 'Pour qu’Android n’arrête pas le suivi.' : 'So Android does not stop tracking.',
      };
  String get clearHistoryTitle => isFr ? 'Effacer l’historique de position' : 'Delete location history';
  String get clearHistoryBody => isFr
      ? 'Toutes les positions GPS enregistrées sur ce téléphone seront supprimées. Les alertes et trajets gardent leur résumé.'
      : 'Every GPS position stored on this phone will be deleted. Alerts and journeys keep their summary.';
  String get delete => isFr ? 'Supprimer' : 'Delete';
  String historyCleared(int count) => isFr ? '$count position(s) supprimée(s).' : '$count position(s) deleted.';
  String get messageSaved => isFr ? 'Message enregistré.' : 'Message saved.';
}
