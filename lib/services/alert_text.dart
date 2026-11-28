import 'package:intl/intl.dart';

/// A contact number is 8 to 15 digits, with an optional leading +.
bool validPhone(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || RegExp(r'[A-Za-z]').hasMatch(trimmed)) return false;
  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  return digits.length >= 8 && digits.length <= 15;
}

/// Five decimals is about 1 m: enough to find someone, shorter on the wire.
/// No "https://": phones still turn maps.google.com/... into a link.
String mapLink(double latitude, double longitude) =>
    'maps.google.com/?q=${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}';

/// "+/-" not "±": "±" is outside the GSM-7 alphabet and would turn the whole
/// SMS into Unicode (70 characters per part instead of 160).
String _accuracy(double? metres, bool french) {
  if (metres == null || metres <= 0 || metres > 5000) return '';
  return ' +/-${metres.round()}m';
}

const _gsmBasic = '@£\$¥èéùìòÇ\nØø\rÅåΔ_ΦΓΛΩΠΨΣΘΞÆæßÉ !"#¤%&\'()*+,-./0123456789:;<=>?'
    '¡ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÑÜ§¿abcdefghijklmnopqrstuvwxyzäöñüà';

const _fold = {
  'á': 'a', 'â': 'a', 'ã': 'a', 'ç': 'c', 'ê': 'e', 'ë': 'e', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'û': 'u', 'ý': 'y', 'ÿ': 'y', 'œ': 'oe',
  'Á': 'A', 'À': 'A', 'Â': 'A', 'Ã': 'A', 'È': 'E', 'Ê': 'E', 'Ë': 'E', 'Í': 'I', 'Ì': 'I',
  'Î': 'I', 'Ï': 'I', 'Ó': 'O', 'Ò': 'O', 'Ô': 'O', 'Õ': 'O', 'Ú': 'U', 'Ù': 'U', 'Û': 'U',
  'Œ': 'OE', '’': "'", '‘': "'", '“': '"', '”': '"', '«': '"', '»': '"', '–': '-', '—': '-',
  '…': '...', '±': '+/-', '\u00a0': ' ', '\u202f': ' ',
};

/// Folds text into the GSM-7 alphabet so an alert fits in one 160-character
/// SMS instead of several 67-character Unicode parts. Anything that cannot be
/// folded becomes "?" rather than forcing Unicode for the whole message.
String gsm7(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    if (_gsmBasic.contains(ch)) {
      out.write(ch);
    } else if (_fold.containsKey(ch)) {
      out.write(_fold[ch]);
    } else {
      out.write('?');
    }
  }
  return out.toString();
}

/// Number of SMS parts the text will use once folded to GSM-7.
int smsParts(String text) {
  final n = gsm7(text).length;
  return n <= 160 ? 1 : (n / 153).ceil();
}

String sosMessage({
  required String name,
  required String distress,
  required DateTime at,
  double? latitude,
  double? longitude,
  double? accuracy,
  String? destination,
  DateTime? expectedArrival,
  bool french = true,
}) {
  // Lightweight: one GSM-7 SMS (<=160 chars) with what a helper needs first:
  // who, that it is an SOS, where, and when. The rest is optional detail.
  final clock = DateFormat('HH:mm dd/MM').format(at);
  final where = (latitude != null && longitude != null)
      ? '${mapLink(latitude, longitude)}${_accuracy(accuracy, french)}'
      : (french ? 'position inconnue' : 'location unknown');
  final buffer = StringBuffer()
    ..write('SOS $name: ')
    ..write(distress.trim())
    ..write(distress.trim().endsWith('.') ? ' ' : '. ')
    ..write('$where $clock');
  if (destination != null && destination.trim().isNotEmpty) {
    final arrival = expectedArrival == null
        ? ''
        : (french
            ? ' Arrivée prévue: ${DateFormat('HH:mm').format(expectedArrival)}.'
            : ' Expected arrival: ${DateFormat('HH:mm').format(expectedArrival)}.');
    buffer.write(
      french
          ? ' Trajet vers ${destination.trim()}.$arrival'
          : ' Journey to ${destination.trim()}.$arrival',
    );
  }
  final full = gsm7(buffer.toString());
  if (full.length <= 160) return full;
  // Too long for one SMS (long name or distress text): keep the essentials.
  final short = gsm7('SOS $name. $where $clock');
  return short.length <= 160 ? short : full;
}

/// The reason line of an overdue-journey alert sent through the Mlinzi server.
/// The server builds the SMS (`SOS <name>: <reason>. <map link> <time>`) from
/// fields, so this stays short enough for one SMS.
String overdueReason({required String destination, required DateTime expectedArrival, bool french = true}) {
  final place = destination.trim().length > 25 ? '${destination.trim().substring(0, 24)}…' : destination.trim();
  final arrival = DateFormat('HH:mm').format(expectedArrival);
  return gsm7(french
      ? 'trajet vers $place non confirmé (arrivée prévue $arrival)'
      : 'has not confirmed arrival at $place (expected $arrival)');
}

String overdueMessage({
  required String name,
  required String destination,
  required DateTime expectedArrival,
  required DateTime at,
  double? latitude,
  double? longitude,
  bool french = true,
}) {
  final arrival = DateFormat('HH:mm').format(expectedArrival);
  final where = (latitude != null && longitude != null)
      ? mapLink(latitude, longitude)
      : (french ? 'dernière position indisponible' : 'last location unavailable');
  final clock = DateFormat('HH:mm').format(at);
  if (french) {
    return gsm7('Contrôle de sécurité : $name a commencé un trajet vers $destination '
        'et n’a pas confirmé son arrivée. Arrivée prévue : $arrival. '
        'Dernière position ($clock) : $where. '
        'Essayez de la ou le joindre et vérifiez qu’elle ou il va bien.');
  }
  return gsm7('Safety check: $name started a journey to $destination and has not '
      'confirmed arrival. Expected arrival was $arrival. '
      'Last available location ($clock): $where. '
      'Please try to make contact and check on their safety.');
}

/// Follow-up sent while an emergency stays active and the phone moves.
String locationUpdateMessage({
  required String name,
  required DateTime at,
  required double latitude,
  required double longitude,
  double? accuracy,
  required int sequence,
  bool french = true,
}) {
  final clock = DateFormat('HH:mm').format(at);
  final link = '${mapLink(latitude, longitude)}${_accuracy(accuracy, french)}';
  return gsm7(french
      ? 'SOS $name - position $sequence a $clock: $link'
      : 'SOS $name - update $sequence at $clock: $link');
}

/// Sent when the user ends an emergency and chooses to reassure contacts.
String safeMessage({required String name, required DateTime at, bool french = true}) {
  final clock = DateFormat('HH:mm').format(at);
  return gsm7(french
      ? 'Mlinzi SOS : $name a indiqué être en sécurité à $clock. L’alerte est terminée.'
      : 'Mlinzi SOS: $name reported being safe at $clock. The alert is over.');
}
