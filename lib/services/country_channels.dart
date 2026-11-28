/// Free and low-cost emergency channels, per country and mobile operator.
///
/// Everything country-specific lives here so Mlinzi can be adapted to a new
/// country or network by editing data, not code. Only add an entry once it has
/// been checked against the operator or regulator: a wrong code or number in an
/// emergency is worse than none.
///
/// Verified (November 2026):
///   Kenya: 999 / 112 police and general emergency, free on all networks;
///          922 medical emergency, announced free on all networks (Aug 2026);
///          Safaricom "Please Call Me" *130*<number># is free and single-step.
/// Not yet verified, so only the GSM emergency number 112 is offered:
///   DRC, Uganda, Rwanda, Tanzania and others.
library;

class EmergencyNumber {
  const EmergencyNumber(this.number, this.labelEn, this.labelFr);
  final String number;
  final String labelEn;
  final String labelFr;
  String label(bool french) => '${french ? labelFr : labelEn} · $number';
}

/// A free "call me back" request that a single-step USSD code can send.
class FreeCallBackCode {
  const FreeCallBackCode({required this.operator, required this.template, required this.nationalPrefix});

  final String operator;

  /// `{n}` is replaced by the contact's national number.
  final String template;

  /// Trunk prefix the operator expects before the national number ("0" in Kenya).
  final String nationalPrefix;
}

class CountryChannels {
  const CountryChannels({
    required this.iso,
    required this.dialCode,
    required this.emergency,
    this.callBack = const {},
  });

  final String iso;
  final String dialCode;
  final List<EmergencyNumber> emergency;

  /// Keyed by the SIM's MCC+MNC (for example 63902 for Safaricom Kenya).
  final Map<String, FreeCallBackCode> callBack;

  /// The USSD code to request a free call-back from [e164] on SIM [mccMnc],
  /// or null when this network has no single-step free code, or when the
  /// contact is not in the same country.
  String? callBackCode(String mccMnc, String e164) {
    final code = callBack[mccMnc];
    if (code == null) return null;
    final digits = e164.replaceAll(RegExp(r'\D'), '');
    if (!digits.startsWith(dialCode)) return null;
    final national = digits.substring(dialCode.length);
    if (national.isEmpty) return null;
    return code.template.replaceAll('{n}', '${code.nationalPrefix}$national');
  }
}

const _gsmEmergency = EmergencyNumber('112', 'Emergency (GSM)', 'Urgence (GSM)');

const _countries = <String, CountryChannels>{
  'KE': CountryChannels(
    iso: 'KE',
    dialCode: '254',
    emergency: [
      EmergencyNumber('999', 'Police / emergency', 'Police / urgence'),
      EmergencyNumber('112', 'Emergency', 'Urgence'),
      EmergencyNumber('922', 'Medical emergency', 'Urgence médicale'),
    ],
    callBack: {
      '63902': FreeCallBackCode(operator: 'Safaricom', template: '*130*{n}#', nationalPrefix: '0'),
    },
  ),
};

/// Channels for the SIM's country (ISO 3166 alpha-2). Unknown countries get
/// 112, which GSM phones treat as an emergency number on any network.
CountryChannels channelsFor(String? iso) {
  final key = (iso ?? '').toUpperCase();
  return _countries[key] ??
      CountryChannels(iso: key, dialCode: '', emergency: const [_gsmEmergency]);
}
