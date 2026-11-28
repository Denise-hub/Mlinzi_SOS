import 'dart:ui' show PlatformDispatcher;

/// A country the contact form can dial. Numbers are stored as E.164.
///
/// The list covers every region known to libphonenumber (generated from its
/// metadata), with the national lengths of mobile numbers so a typo is caught
/// before an emergency SMS is addressed to it.
class DialCountry {
  const DialCountry({
    required this.iso,
    required this.dial,
    required this.nameEn,
    required this.nameFr,
    required this.lengths,
    this.example = '',
    this.primary = false,
  });

  final String iso;
  final String dial;
  final String nameEn;
  final String nameFr;

  /// Accepted lengths of the national number (without trunk 0).
  final List<int> lengths;

  /// An example national mobile number, used as a hint.
  final String example;

  /// True for the main region of a shared dial code (+1 is the United States).
  final bool primary;

  String name({required bool french}) => french ? nameFr : nameEn;

  /// Flag emoji built from the ISO code.
  String get flag {
    if (iso.length != 2) return '🌐';
    const base = 0x1F1E6;
    final a = iso.codeUnitAt(0) - 0x41;
    final b = iso.codeUnitAt(1) - 0x41;
    if (a < 0 || a > 25 || b < 0 || b > 25) return '🌐';
    return String.fromCharCodes([base + a, base + b]);
  }

  /// Kept for older call sites and tests.
  int get length => lengths.last;

  static DialCountry get kenya => byIso('KE');
  static DialCountry get drc => byIso('CD');

  static const all = <DialCountry>[
  DialCountry(iso: 'AC', dial: '247', nameEn: 'Ascension Island', nameFr: 'Île de l’Ascension', lengths: [5], example: '40123', primary: true),
  DialCountry(iso: 'AD', dial: '376', nameEn: 'Andorra', nameFr: 'Andorre', lengths: [6, 9], example: '312345', primary: true),
  DialCountry(iso: 'AE', dial: '971', nameEn: 'United Arab Emirates', nameFr: 'Émirats arabes unis', lengths: [9], example: '501234567', primary: true),
  DialCountry(iso: 'AF', dial: '93', nameEn: 'Afghanistan', nameFr: 'Afghanistan', lengths: [9], example: '701234567', primary: true),
  DialCountry(iso: 'AG', dial: '1', nameEn: 'Antigua & Barbuda', nameFr: 'Antigua-et-Barbuda', lengths: [10], example: '2684641234'),
  DialCountry(iso: 'AI', dial: '1', nameEn: 'Anguilla', nameFr: 'Anguilla', lengths: [10], example: '2642351234'),
  DialCountry(iso: 'AL', dial: '355', nameEn: 'Albania', nameFr: 'Albanie', lengths: [9], example: '672123456', primary: true),
  DialCountry(iso: 'AM', dial: '374', nameEn: 'Armenia', nameFr: 'Arménie', lengths: [8], example: '77123456', primary: true),
  DialCountry(iso: 'AO', dial: '244', nameEn: 'Angola', nameFr: 'Angola', lengths: [9], example: '923123456', primary: true),
  DialCountry(iso: 'AR', dial: '54', nameEn: 'Argentina', nameFr: 'Argentine', lengths: [10, 11], example: '91123456789', primary: true),
  DialCountry(iso: 'AS', dial: '1', nameEn: 'American Samoa', nameFr: 'Samoa américaines', lengths: [10], example: '6847331234'),
  DialCountry(iso: 'AT', dial: '43', nameEn: 'Austria', nameFr: 'Autriche', lengths: [7, 8, 9, 10, 11, 12, 13], example: '664123456', primary: true),
  DialCountry(iso: 'AU', dial: '61', nameEn: 'Australia', nameFr: 'Australie', lengths: [9], example: '412345678', primary: true),
  DialCountry(iso: 'AW', dial: '297', nameEn: 'Aruba', nameFr: 'Aruba', lengths: [7], example: '5601234', primary: true),
  DialCountry(iso: 'AX', dial: '358', nameEn: 'Åland Islands', nameFr: 'Îles Åland', lengths: [6, 7, 8, 9, 10], example: '412345678'),
  DialCountry(iso: 'AZ', dial: '994', nameEn: 'Azerbaijan', nameFr: 'Azerbaïdjan', lengths: [9], example: '401234567', primary: true),
  DialCountry(iso: 'BA', dial: '387', nameEn: 'Bosnia & Herzegovina', nameFr: 'Bosnie-Herzégovine', lengths: [8, 9], example: '61123456', primary: true),
  DialCountry(iso: 'BB', dial: '1', nameEn: 'Barbados', nameFr: 'Barbade', lengths: [10], example: '2462501234'),
  DialCountry(iso: 'BD', dial: '880', nameEn: 'Bangladesh', nameFr: 'Bangladesh', lengths: [10], example: '1812345678', primary: true),
  DialCountry(iso: 'BE', dial: '32', nameEn: 'Belgium', nameFr: 'Belgique', lengths: [9], example: '450001234', primary: true),
  DialCountry(iso: 'BF', dial: '226', nameEn: 'Burkina Faso', nameFr: 'Burkina Faso', lengths: [8], example: '70123456', primary: true),
  DialCountry(iso: 'BG', dial: '359', nameEn: 'Bulgaria', nameFr: 'Bulgarie', lengths: [8, 9], example: '43012345', primary: true),
  DialCountry(iso: 'BH', dial: '973', nameEn: 'Bahrain', nameFr: 'Bahreïn', lengths: [8], example: '36001234', primary: true),
  DialCountry(iso: 'BI', dial: '257', nameEn: 'Burundi', nameFr: 'Burundi', lengths: [8], example: '79561234', primary: true),
  DialCountry(iso: 'BJ', dial: '229', nameEn: 'Benin', nameFr: 'Bénin', lengths: [10], example: '195123456', primary: true),
  DialCountry(iso: 'BL', dial: '590', nameEn: 'St. Barthélemy', nameFr: 'Saint-Barthélemy', lengths: [9], example: '690001234'),
  DialCountry(iso: 'BM', dial: '1', nameEn: 'Bermuda', nameFr: 'Bermudes', lengths: [10], example: '4413701234'),
  DialCountry(iso: 'BN', dial: '673', nameEn: 'Brunei', nameFr: 'Brunei', lengths: [7], example: '7123456', primary: true),
  DialCountry(iso: 'BO', dial: '591', nameEn: 'Bolivia', nameFr: 'Bolivie', lengths: [8], example: '71234567', primary: true),
  DialCountry(iso: 'BQ', dial: '599', nameEn: 'Caribbean Netherlands', nameFr: 'Pays-Bas caribéens', lengths: [7], example: '3181234'),
  DialCountry(iso: 'BR', dial: '55', nameEn: 'Brazil', nameFr: 'Brésil', lengths: [10, 11], example: '11961234567', primary: true),
  DialCountry(iso: 'BS', dial: '1', nameEn: 'Bahamas', nameFr: 'Bahamas', lengths: [10], example: '2423591234'),
  DialCountry(iso: 'BT', dial: '975', nameEn: 'Bhutan', nameFr: 'Bhoutan', lengths: [8], example: '17123456', primary: true),
  DialCountry(iso: 'BW', dial: '267', nameEn: 'Botswana', nameFr: 'Botswana', lengths: [8], example: '71123456', primary: true),
  DialCountry(iso: 'BY', dial: '375', nameEn: 'Belarus', nameFr: 'Biélorussie', lengths: [9], example: '294911911', primary: true),
  DialCountry(iso: 'BZ', dial: '501', nameEn: 'Belize', nameFr: 'Belize', lengths: [7], example: '6221234', primary: true),
  DialCountry(iso: 'CA', dial: '1', nameEn: 'Canada', nameFr: 'Canada', lengths: [10], example: '5062345678'),
  DialCountry(iso: 'CC', dial: '61', nameEn: 'Cocos (Keeling) Islands', nameFr: 'Îles Cocos', lengths: [9], example: '412345678'),
  DialCountry(iso: 'CD', dial: '243', nameEn: 'DR Congo', nameFr: 'RD Congo', lengths: [7, 9], example: '991234567', primary: true),
  DialCountry(iso: 'CF', dial: '236', nameEn: 'Central African Republic', nameFr: 'République centrafricaine', lengths: [8], example: '70012345', primary: true),
  DialCountry(iso: 'CG', dial: '242', nameEn: 'Congo (Brazzaville)', nameFr: 'Congo (Brazzaville)', lengths: [9], example: '61234567', primary: true),
  DialCountry(iso: 'CH', dial: '41', nameEn: 'Switzerland', nameFr: 'Suisse', lengths: [9], example: '781234567', primary: true),
  DialCountry(iso: 'CI', dial: '225', nameEn: 'Côte d’Ivoire', nameFr: 'Côte d’Ivoire', lengths: [10], example: '123456789', primary: true),
  DialCountry(iso: 'CK', dial: '682', nameEn: 'Cook Islands', nameFr: 'Îles Cook', lengths: [5], example: '71234', primary: true),
  DialCountry(iso: 'CL', dial: '56', nameEn: 'Chile', nameFr: 'Chili', lengths: [9], example: '221234567', primary: true),
  DialCountry(iso: 'CM', dial: '237', nameEn: 'Cameroon', nameFr: 'Cameroun', lengths: [9], example: '671234567', primary: true),
  DialCountry(iso: 'CN', dial: '86', nameEn: 'China', nameFr: 'Chine', lengths: [11], example: '13123456789', primary: true),
  DialCountry(iso: 'CO', dial: '57', nameEn: 'Colombia', nameFr: 'Colombie', lengths: [10], example: '3211234567', primary: true),
  DialCountry(iso: 'CR', dial: '506', nameEn: 'Costa Rica', nameFr: 'Costa Rica', lengths: [8], example: '83123456', primary: true),
  DialCountry(iso: 'CU', dial: '53', nameEn: 'Cuba', nameFr: 'Cuba', lengths: [8], example: '51234567', primary: true),
  DialCountry(iso: 'CV', dial: '238', nameEn: 'Cape Verde', nameFr: 'Cap-Vert', lengths: [7], example: '9911234', primary: true),
  DialCountry(iso: 'CW', dial: '599', nameEn: 'Curaçao', nameFr: 'Curaçao', lengths: [7, 8], example: '95181234', primary: true),
  DialCountry(iso: 'CX', dial: '61', nameEn: 'Christmas Island', nameFr: 'Île Christmas', lengths: [9], example: '412345678'),
  DialCountry(iso: 'CY', dial: '357', nameEn: 'Cyprus', nameFr: 'Chypre', lengths: [8], example: '96123456', primary: true),
  DialCountry(iso: 'CZ', dial: '420', nameEn: 'Czechia', nameFr: 'Tchéquie', lengths: [9], example: '601123456', primary: true),
  DialCountry(iso: 'DE', dial: '49', nameEn: 'Germany', nameFr: 'Allemagne', lengths: [10, 11], example: '15123456789', primary: true),
  DialCountry(iso: 'DJ', dial: '253', nameEn: 'Djibouti', nameFr: 'Djibouti', lengths: [8], example: '77831001', primary: true),
  DialCountry(iso: 'DK', dial: '45', nameEn: 'Denmark', nameFr: 'Danemark', lengths: [8], example: '34412345', primary: true),
  DialCountry(iso: 'DM', dial: '1', nameEn: 'Dominica', nameFr: 'Dominique', lengths: [10], example: '7672251234'),
  DialCountry(iso: 'DO', dial: '1', nameEn: 'Dominican Republic', nameFr: 'République dominicaine', lengths: [10], example: '8092345678'),
  DialCountry(iso: 'DZ', dial: '213', nameEn: 'Algeria', nameFr: 'Algérie', lengths: [9], example: '551234567', primary: true),
  DialCountry(iso: 'EC', dial: '593', nameEn: 'Ecuador', nameFr: 'Équateur', lengths: [9], example: '991234567', primary: true),
  DialCountry(iso: 'EE', dial: '372', nameEn: 'Estonia', nameFr: 'Estonie', lengths: [7, 8], example: '51234567', primary: true),
  DialCountry(iso: 'EG', dial: '20', nameEn: 'Egypt', nameFr: 'Égypte', lengths: [10], example: '1001234567', primary: true),
  DialCountry(iso: 'EH', dial: '212', nameEn: 'Western Sahara', nameFr: 'Sahara occidental', lengths: [9], example: '650123456'),
  DialCountry(iso: 'ER', dial: '291', nameEn: 'Eritrea', nameFr: 'Érythrée', lengths: [7], example: '7123456', primary: true),
  DialCountry(iso: 'ES', dial: '34', nameEn: 'Spain', nameFr: 'Espagne', lengths: [9], example: '612345678', primary: true),
  DialCountry(iso: 'ET', dial: '251', nameEn: 'Ethiopia', nameFr: 'Éthiopie', lengths: [9], example: '911234567', primary: true),
  DialCountry(iso: 'FI', dial: '358', nameEn: 'Finland', nameFr: 'Finlande', lengths: [6, 7, 8, 9, 10], example: '412345678', primary: true),
  DialCountry(iso: 'FJ', dial: '679', nameEn: 'Fiji', nameFr: 'Fidji', lengths: [7], example: '7012345', primary: true),
  DialCountry(iso: 'FK', dial: '500', nameEn: 'Falkland Islands', nameFr: 'Îles Malouines', lengths: [5], example: '51234', primary: true),
  DialCountry(iso: 'FM', dial: '691', nameEn: 'Micronesia', nameFr: 'Micronésie', lengths: [7], example: '3501234', primary: true),
  DialCountry(iso: 'FO', dial: '298', nameEn: 'Faroe Islands', nameFr: 'Îles Féroé', lengths: [6], example: '211234', primary: true),
  DialCountry(iso: 'FR', dial: '33', nameEn: 'France', nameFr: 'France', lengths: [9], example: '612345678', primary: true),
  DialCountry(iso: 'GA', dial: '241', nameEn: 'Gabon', nameFr: 'Gabon', lengths: [7, 8], example: '6031234', primary: true),
  DialCountry(iso: 'GB', dial: '44', nameEn: 'United Kingdom', nameFr: 'Royaume-Uni', lengths: [10], example: '7400123456', primary: true),
  DialCountry(iso: 'GD', dial: '1', nameEn: 'Grenada', nameFr: 'Grenade', lengths: [10], example: '4734031234'),
  DialCountry(iso: 'GE', dial: '995', nameEn: 'Georgia', nameFr: 'Géorgie', lengths: [9], example: '555123456', primary: true),
  DialCountry(iso: 'GF', dial: '594', nameEn: 'French Guiana', nameFr: 'Guyane française', lengths: [9], example: '694201234', primary: true),
  DialCountry(iso: 'GG', dial: '44', nameEn: 'Guernsey', nameFr: 'Guernesey', lengths: [10], example: '7781123456'),
  DialCountry(iso: 'GH', dial: '233', nameEn: 'Ghana', nameFr: 'Ghana', lengths: [9], example: '231234567', primary: true),
  DialCountry(iso: 'GI', dial: '350', nameEn: 'Gibraltar', nameFr: 'Gibraltar', lengths: [8], example: '57123456', primary: true),
  DialCountry(iso: 'GL', dial: '299', nameEn: 'Greenland', nameFr: 'Groenland', lengths: [6], example: '221234', primary: true),
  DialCountry(iso: 'GM', dial: '220', nameEn: 'Gambia', nameFr: 'Gambie', lengths: [7, 9], example: '3012345', primary: true),
  DialCountry(iso: 'GN', dial: '224', nameEn: 'Guinea', nameFr: 'Guinée', lengths: [9], example: '601123456', primary: true),
  DialCountry(iso: 'GP', dial: '590', nameEn: 'Guadeloupe', nameFr: 'Guadeloupe', lengths: [9], example: '690001234', primary: true),
  DialCountry(iso: 'GQ', dial: '240', nameEn: 'Equatorial Guinea', nameFr: 'Guinée équatoriale', lengths: [9], example: '222123456', primary: true),
  DialCountry(iso: 'GR', dial: '30', nameEn: 'Greece', nameFr: 'Grèce', lengths: [10], example: '6912345678', primary: true),
  DialCountry(iso: 'GT', dial: '502', nameEn: 'Guatemala', nameFr: 'Guatemala', lengths: [8], example: '51234567', primary: true),
  DialCountry(iso: 'GU', dial: '1', nameEn: 'Guam', nameFr: 'Guam', lengths: [10], example: '6713001234'),
  DialCountry(iso: 'GW', dial: '245', nameEn: 'Guinea-Bissau', nameFr: 'Guinée-Bissau', lengths: [9], example: '955012345', primary: true),
  DialCountry(iso: 'GY', dial: '592', nameEn: 'Guyana', nameFr: 'Guyana', lengths: [7], example: '6091234', primary: true),
  DialCountry(iso: 'HK', dial: '852', nameEn: 'Hong Kong SAR China', nameFr: 'R.A.S. chinoise de Hong Kong', lengths: [8], example: '51234567', primary: true),
  DialCountry(iso: 'HN', dial: '504', nameEn: 'Honduras', nameFr: 'Honduras', lengths: [8], example: '91234567', primary: true),
  DialCountry(iso: 'HR', dial: '385', nameEn: 'Croatia', nameFr: 'Croatie', lengths: [8, 9], example: '921234567', primary: true),
  DialCountry(iso: 'HT', dial: '509', nameEn: 'Haiti', nameFr: 'Haïti', lengths: [8], example: '34101234', primary: true),
  DialCountry(iso: 'HU', dial: '36', nameEn: 'Hungary', nameFr: 'Hongrie', lengths: [9], example: '201234567', primary: true),
  DialCountry(iso: 'ID', dial: '62', nameEn: 'Indonesia', nameFr: 'Indonésie', lengths: [9, 10, 11, 12], example: '812345678', primary: true),
  DialCountry(iso: 'IE', dial: '353', nameEn: 'Ireland', nameFr: 'Irlande', lengths: [9], example: '850123456', primary: true),
  DialCountry(iso: 'IL', dial: '972', nameEn: 'Israel', nameFr: 'Israël', lengths: [9], example: '502345678', primary: true),
  DialCountry(iso: 'IM', dial: '44', nameEn: 'Isle of Man', nameFr: 'Île de Man', lengths: [10], example: '7924123456'),
  DialCountry(iso: 'IN', dial: '91', nameEn: 'India', nameFr: 'Inde', lengths: [10], example: '8123456789', primary: true),
  DialCountry(iso: 'IO', dial: '246', nameEn: 'British Indian Ocean Territory', nameFr: 'Territoire britannique de l’océan Indien', lengths: [7], example: '3801234', primary: true),
  DialCountry(iso: 'IQ', dial: '964', nameEn: 'Iraq', nameFr: 'Irak', lengths: [10], example: '7912345678', primary: true),
  DialCountry(iso: 'IR', dial: '98', nameEn: 'Iran', nameFr: 'Iran', lengths: [10], example: '9123456789', primary: true),
  DialCountry(iso: 'IS', dial: '354', nameEn: 'Iceland', nameFr: 'Islande', lengths: [7, 9], example: '6111234', primary: true),
  DialCountry(iso: 'IT', dial: '39', nameEn: 'Italy', nameFr: 'Italie', lengths: [9, 10], example: '3123456789', primary: true),
  DialCountry(iso: 'JE', dial: '44', nameEn: 'Jersey', nameFr: 'Jersey', lengths: [10], example: '7797712345'),
  DialCountry(iso: 'JM', dial: '1', nameEn: 'Jamaica', nameFr: 'Jamaïque', lengths: [10], example: '8762101234'),
  DialCountry(iso: 'JO', dial: '962', nameEn: 'Jordan', nameFr: 'Jordanie', lengths: [9], example: '790123456', primary: true),
  DialCountry(iso: 'JP', dial: '81', nameEn: 'Japan', nameFr: 'Japon', lengths: [10], example: '9012345678', primary: true),
  DialCountry(iso: 'KE', dial: '254', nameEn: 'Kenya', nameFr: 'Kenya', lengths: [9], example: '712123456', primary: true),
  DialCountry(iso: 'KG', dial: '996', nameEn: 'Kyrgyzstan', nameFr: 'Kirghizstan', lengths: [9], example: '700123456', primary: true),
  DialCountry(iso: 'KH', dial: '855', nameEn: 'Cambodia', nameFr: 'Cambodge', lengths: [8, 9], example: '91234567', primary: true),
  DialCountry(iso: 'KI', dial: '686', nameEn: 'Kiribati', nameFr: 'Kiribati', lengths: [8], example: '72001234', primary: true),
  DialCountry(iso: 'KM', dial: '269', nameEn: 'Comoros', nameFr: 'Comores', lengths: [7], example: '3212345', primary: true),
  DialCountry(iso: 'KN', dial: '1', nameEn: 'St. Kitts & Nevis', nameFr: 'Saint-Christophe-et-Niévès', lengths: [10], example: '8697652917'),
  DialCountry(iso: 'KP', dial: '850', nameEn: 'North Korea', nameFr: 'Corée du Nord', lengths: [10], example: '1921234567', primary: true),
  DialCountry(iso: 'KR', dial: '82', nameEn: 'South Korea', nameFr: 'Corée du Sud', lengths: [9, 10], example: '1020000000', primary: true),
  DialCountry(iso: 'KW', dial: '965', nameEn: 'Kuwait', nameFr: 'Koweït', lengths: [8], example: '50012345', primary: true),
  DialCountry(iso: 'KY', dial: '1', nameEn: 'Cayman Islands', nameFr: 'Îles Caïmans', lengths: [10], example: '3453231234'),
  DialCountry(iso: 'KZ', dial: '7', nameEn: 'Kazakhstan', nameFr: 'Kazakhstan', lengths: [10], example: '7710009998'),
  DialCountry(iso: 'LA', dial: '856', nameEn: 'Laos', nameFr: 'Laos', lengths: [9, 10], example: '2023123456', primary: true),
  DialCountry(iso: 'LB', dial: '961', nameEn: 'Lebanon', nameFr: 'Liban', lengths: [7, 8], example: '71123456', primary: true),
  DialCountry(iso: 'LC', dial: '1', nameEn: 'St. Lucia', nameFr: 'Sainte-Lucie', lengths: [10], example: '7582845678'),
  DialCountry(iso: 'LI', dial: '423', nameEn: 'Liechtenstein', nameFr: 'Liechtenstein', lengths: [7, 9], example: '660234567', primary: true),
  DialCountry(iso: 'LK', dial: '94', nameEn: 'Sri Lanka', nameFr: 'Sri Lanka', lengths: [9], example: '712345678', primary: true),
  DialCountry(iso: 'LR', dial: '231', nameEn: 'Liberia', nameFr: 'Liberia', lengths: [7, 9], example: '770123456', primary: true),
  DialCountry(iso: 'LS', dial: '266', nameEn: 'Lesotho', nameFr: 'Lesotho', lengths: [8], example: '50123456', primary: true),
  DialCountry(iso: 'LT', dial: '370', nameEn: 'Lithuania', nameFr: 'Lituanie', lengths: [8], example: '61234567', primary: true),
  DialCountry(iso: 'LU', dial: '352', nameEn: 'Luxembourg', nameFr: 'Luxembourg', lengths: [9], example: '628123456', primary: true),
  DialCountry(iso: 'LV', dial: '371', nameEn: 'Latvia', nameFr: 'Lettonie', lengths: [8], example: '21234567', primary: true),
  DialCountry(iso: 'LY', dial: '218', nameEn: 'Libya', nameFr: 'Libye', lengths: [9], example: '912345678', primary: true),
  DialCountry(iso: 'MA', dial: '212', nameEn: 'Morocco', nameFr: 'Maroc', lengths: [9], example: '650123456', primary: true),
  DialCountry(iso: 'MC', dial: '377', nameEn: 'Monaco', nameFr: 'Monaco', lengths: [8, 9], example: '612345678', primary: true),
  DialCountry(iso: 'MD', dial: '373', nameEn: 'Moldova', nameFr: 'Moldavie', lengths: [8], example: '62112345', primary: true),
  DialCountry(iso: 'ME', dial: '382', nameEn: 'Montenegro', nameFr: 'Monténégro', lengths: [8], example: '60123456', primary: true),
  DialCountry(iso: 'MF', dial: '590', nameEn: 'St. Martin', nameFr: 'Saint-Martin', lengths: [9], example: '690001234'),
  DialCountry(iso: 'MG', dial: '261', nameEn: 'Madagascar', nameFr: 'Madagascar', lengths: [9], example: '321234567', primary: true),
  DialCountry(iso: 'MH', dial: '692', nameEn: 'Marshall Islands', nameFr: 'Îles Marshall', lengths: [7], example: '2351234', primary: true),
  DialCountry(iso: 'MK', dial: '389', nameEn: 'North Macedonia', nameFr: 'Macédoine du Nord', lengths: [8], example: '72345678', primary: true),
  DialCountry(iso: 'ML', dial: '223', nameEn: 'Mali', nameFr: 'Mali', lengths: [8], example: '65012345', primary: true),
  DialCountry(iso: 'MM', dial: '95', nameEn: 'Myanmar (Burma)', nameFr: 'Myanmar (Birmanie)', lengths: [7, 8, 9, 10], example: '92123456', primary: true),
  DialCountry(iso: 'MN', dial: '976', nameEn: 'Mongolia', nameFr: 'Mongolie', lengths: [8], example: '88123456', primary: true),
  DialCountry(iso: 'MO', dial: '853', nameEn: 'Macao SAR China', nameFr: 'R.A.S. chinoise de Macao', lengths: [8], example: '66123456', primary: true),
  DialCountry(iso: 'MP', dial: '1', nameEn: 'Northern Mariana Islands', nameFr: 'Îles Mariannes du Nord', lengths: [10], example: '6702345678'),
  DialCountry(iso: 'MQ', dial: '596', nameEn: 'Martinique', nameFr: 'Martinique', lengths: [9], example: '696201234', primary: true),
  DialCountry(iso: 'MR', dial: '222', nameEn: 'Mauritania', nameFr: 'Mauritanie', lengths: [8], example: '22123456', primary: true),
  DialCountry(iso: 'MS', dial: '1', nameEn: 'Montserrat', nameFr: 'Montserrat', lengths: [10], example: '6644923456'),
  DialCountry(iso: 'MT', dial: '356', nameEn: 'Malta', nameFr: 'Malte', lengths: [8], example: '96961234', primary: true),
  DialCountry(iso: 'MU', dial: '230', nameEn: 'Mauritius', nameFr: 'Maurice', lengths: [8], example: '52512345', primary: true),
  DialCountry(iso: 'MV', dial: '960', nameEn: 'Maldives', nameFr: 'Maldives', lengths: [7], example: '7712345', primary: true),
  DialCountry(iso: 'MW', dial: '265', nameEn: 'Malawi', nameFr: 'Malawi', lengths: [9], example: '991234567', primary: true),
  DialCountry(iso: 'MX', dial: '52', nameEn: 'Mexico', nameFr: 'Mexique', lengths: [10], example: '2221234567', primary: true),
  DialCountry(iso: 'MY', dial: '60', nameEn: 'Malaysia', nameFr: 'Malaisie', lengths: [9, 10], example: '123456789', primary: true),
  DialCountry(iso: 'MZ', dial: '258', nameEn: 'Mozambique', nameFr: 'Mozambique', lengths: [9], example: '821234567', primary: true),
  DialCountry(iso: 'NA', dial: '264', nameEn: 'Namibia', nameFr: 'Namibie', lengths: [9], example: '811234567', primary: true),
  DialCountry(iso: 'NC', dial: '687', nameEn: 'New Caledonia', nameFr: 'Nouvelle-Calédonie', lengths: [6], example: '751234', primary: true),
  DialCountry(iso: 'NE', dial: '227', nameEn: 'Niger', nameFr: 'Niger', lengths: [8], example: '93123456', primary: true),
  DialCountry(iso: 'NF', dial: '672', nameEn: 'Norfolk Island', nameFr: 'Île Norfolk', lengths: [6], example: '381234', primary: true),
  DialCountry(iso: 'NG', dial: '234', nameEn: 'Nigeria', nameFr: 'Nigeria', lengths: [10], example: '8021234567', primary: true),
  DialCountry(iso: 'NI', dial: '505', nameEn: 'Nicaragua', nameFr: 'Nicaragua', lengths: [8], example: '81234567', primary: true),
  DialCountry(iso: 'NL', dial: '31', nameEn: 'Netherlands', nameFr: 'Pays-Bas', lengths: [9, 11], example: '612345678', primary: true),
  DialCountry(iso: 'NO', dial: '47', nameEn: 'Norway', nameFr: 'Norvège', lengths: [8], example: '40612345', primary: true),
  DialCountry(iso: 'NP', dial: '977', nameEn: 'Nepal', nameFr: 'Népal', lengths: [10], example: '9841234567', primary: true),
  DialCountry(iso: 'NR', dial: '674', nameEn: 'Nauru', nameFr: 'Nauru', lengths: [7], example: '5551234', primary: true),
  DialCountry(iso: 'NU', dial: '683', nameEn: 'Niue', nameFr: 'Niue', lengths: [4, 7], example: '8884012', primary: true),
  DialCountry(iso: 'NZ', dial: '64', nameEn: 'New Zealand', nameFr: 'Nouvelle-Zélande', lengths: [8, 9, 10], example: '211234567', primary: true),
  DialCountry(iso: 'OM', dial: '968', nameEn: 'Oman', nameFr: 'Oman', lengths: [8], example: '92123456', primary: true),
  DialCountry(iso: 'PA', dial: '507', nameEn: 'Panama', nameFr: 'Panama', lengths: [7, 8], example: '61234567', primary: true),
  DialCountry(iso: 'PE', dial: '51', nameEn: 'Peru', nameFr: 'Pérou', lengths: [9], example: '912345678', primary: true),
  DialCountry(iso: 'PF', dial: '689', nameEn: 'French Polynesia', nameFr: 'Polynésie française', lengths: [8], example: '87123456', primary: true),
  DialCountry(iso: 'PG', dial: '675', nameEn: 'Papua New Guinea', nameFr: 'Papouasie-Nouvelle-Guinée', lengths: [8], example: '70123456', primary: true),
  DialCountry(iso: 'PH', dial: '63', nameEn: 'Philippines', nameFr: 'Philippines', lengths: [10], example: '9051234567', primary: true),
  DialCountry(iso: 'PK', dial: '92', nameEn: 'Pakistan', nameFr: 'Pakistan', lengths: [10], example: '3012345678', primary: true),
  DialCountry(iso: 'PL', dial: '48', nameEn: 'Poland', nameFr: 'Pologne', lengths: [9], example: '512345678', primary: true),
  DialCountry(iso: 'PM', dial: '508', nameEn: 'St. Pierre & Miquelon', nameFr: 'Saint-Pierre-et-Miquelon', lengths: [6, 9], example: '551234', primary: true),
  DialCountry(iso: 'PR', dial: '1', nameEn: 'Puerto Rico', nameFr: 'Porto Rico', lengths: [10], example: '7872345678'),
  DialCountry(iso: 'PS', dial: '970', nameEn: 'Palestinian Territories', nameFr: 'Territoires palestiniens', lengths: [9], example: '599123456', primary: true),
  DialCountry(iso: 'PT', dial: '351', nameEn: 'Portugal', nameFr: 'Portugal', lengths: [9], example: '912345678', primary: true),
  DialCountry(iso: 'PW', dial: '680', nameEn: 'Palau', nameFr: 'Palaos', lengths: [7], example: '6201234', primary: true),
  DialCountry(iso: 'PY', dial: '595', nameEn: 'Paraguay', nameFr: 'Paraguay', lengths: [9], example: '961456789', primary: true),
  DialCountry(iso: 'QA', dial: '974', nameEn: 'Qatar', nameFr: 'Qatar', lengths: [8], example: '33123456', primary: true),
  DialCountry(iso: 'RE', dial: '262', nameEn: 'Réunion', nameFr: 'La Réunion', lengths: [9], example: '692123456', primary: true),
  DialCountry(iso: 'RO', dial: '40', nameEn: 'Romania', nameFr: 'Roumanie', lengths: [9], example: '712034567', primary: true),
  DialCountry(iso: 'RS', dial: '381', nameEn: 'Serbia', nameFr: 'Serbie', lengths: [8, 9, 10], example: '601234567', primary: true),
  DialCountry(iso: 'RU', dial: '7', nameEn: 'Russia', nameFr: 'Russie', lengths: [10], example: '9123456789', primary: true),
  DialCountry(iso: 'RW', dial: '250', nameEn: 'Rwanda', nameFr: 'Rwanda', lengths: [9], example: '720123456', primary: true),
  DialCountry(iso: 'SA', dial: '966', nameEn: 'Saudi Arabia', nameFr: 'Arabie saoudite', lengths: [9], example: '512345678', primary: true),
  DialCountry(iso: 'SB', dial: '677', nameEn: 'Solomon Islands', nameFr: 'Îles Salomon', lengths: [5, 7], example: '7421234', primary: true),
  DialCountry(iso: 'SC', dial: '248', nameEn: 'Seychelles', nameFr: 'Seychelles', lengths: [7], example: '2510123', primary: true),
  DialCountry(iso: 'SD', dial: '249', nameEn: 'Sudan', nameFr: 'Soudan', lengths: [9], example: '911231234', primary: true),
  DialCountry(iso: 'SE', dial: '46', nameEn: 'Sweden', nameFr: 'Suède', lengths: [9], example: '701234567', primary: true),
  DialCountry(iso: 'SG', dial: '65', nameEn: 'Singapore', nameFr: 'Singapour', lengths: [8], example: '81234567', primary: true),
  DialCountry(iso: 'SH', dial: '290', nameEn: 'St. Helena', nameFr: 'Sainte-Hélène', lengths: [5], example: '51234', primary: true),
  DialCountry(iso: 'SI', dial: '386', nameEn: 'Slovenia', nameFr: 'Slovénie', lengths: [8], example: '31234567', primary: true),
  DialCountry(iso: 'SJ', dial: '47', nameEn: 'Svalbard & Jan Mayen', nameFr: 'Svalbard et Jan Mayen', lengths: [8], example: '41234567'),
  DialCountry(iso: 'SK', dial: '421', nameEn: 'Slovakia', nameFr: 'Slovaquie', lengths: [9], example: '912123456', primary: true),
  DialCountry(iso: 'SL', dial: '232', nameEn: 'Sierra Leone', nameFr: 'Sierra Leone', lengths: [8], example: '25123456', primary: true),
  DialCountry(iso: 'SM', dial: '378', nameEn: 'San Marino', nameFr: 'Saint-Marin', lengths: [8], example: '66661212', primary: true),
  DialCountry(iso: 'SN', dial: '221', nameEn: 'Senegal', nameFr: 'Sénégal', lengths: [9], example: '701234567', primary: true),
  DialCountry(iso: 'SO', dial: '252', nameEn: 'Somalia', nameFr: 'Somalie', lengths: [7, 8, 9], example: '71123456', primary: true),
  DialCountry(iso: 'SR', dial: '597', nameEn: 'Suriname', nameFr: 'Suriname', lengths: [7], example: '7412345', primary: true),
  DialCountry(iso: 'SS', dial: '211', nameEn: 'South Sudan', nameFr: 'Soudan du Sud', lengths: [9], example: '977123456', primary: true),
  DialCountry(iso: 'ST', dial: '239', nameEn: 'São Tomé & Príncipe', nameFr: 'Sao Tomé-et-Principe', lengths: [7], example: '9812345', primary: true),
  DialCountry(iso: 'SV', dial: '503', nameEn: 'El Salvador', nameFr: 'Salvador', lengths: [8], example: '70123456', primary: true),
  DialCountry(iso: 'SX', dial: '1', nameEn: 'Sint Maarten', nameFr: 'Saint-Martin (partie néerlandaise)', lengths: [10], example: '7215205678'),
  DialCountry(iso: 'SY', dial: '963', nameEn: 'Syria', nameFr: 'Syrie', lengths: [9], example: '944567890', primary: true),
  DialCountry(iso: 'SZ', dial: '268', nameEn: 'Eswatini', nameFr: 'Eswatini', lengths: [8], example: '76123456', primary: true),
  DialCountry(iso: 'TA', dial: '290', nameEn: 'Tristan da Cunha', nameFr: 'Tristan da Cunha', lengths: [4], example: ''),
  DialCountry(iso: 'TC', dial: '1', nameEn: 'Turks & Caicos Islands', nameFr: 'Îles Turques-et-Caïques', lengths: [10], example: '6492311234'),
  DialCountry(iso: 'TD', dial: '235', nameEn: 'Chad', nameFr: 'Tchad', lengths: [8], example: '63012345', primary: true),
  DialCountry(iso: 'TG', dial: '228', nameEn: 'Togo', nameFr: 'Togo', lengths: [8], example: '90112345', primary: true),
  DialCountry(iso: 'TH', dial: '66', nameEn: 'Thailand', nameFr: 'Thaïlande', lengths: [9], example: '812345678', primary: true),
  DialCountry(iso: 'TJ', dial: '992', nameEn: 'Tajikistan', nameFr: 'Tadjikistan', lengths: [9], example: '917123456', primary: true),
  DialCountry(iso: 'TK', dial: '690', nameEn: 'Tokelau', nameFr: 'Tokelau', lengths: [4, 5, 6, 7], example: '7290', primary: true),
  DialCountry(iso: 'TL', dial: '670', nameEn: 'Timor-Leste', nameFr: 'Timor oriental', lengths: [8], example: '77212345', primary: true),
  DialCountry(iso: 'TM', dial: '993', nameEn: 'Turkmenistan', nameFr: 'Turkménistan', lengths: [8], example: '66123456', primary: true),
  DialCountry(iso: 'TN', dial: '216', nameEn: 'Tunisia', nameFr: 'Tunisie', lengths: [8], example: '20123456', primary: true),
  DialCountry(iso: 'TO', dial: '676', nameEn: 'Tonga', nameFr: 'Tonga', lengths: [7], example: '7715123', primary: true),
  DialCountry(iso: 'TR', dial: '90', nameEn: 'Türkiye', nameFr: 'Turquie', lengths: [10], example: '5012345678', primary: true),
  DialCountry(iso: 'TT', dial: '1', nameEn: 'Trinidad & Tobago', nameFr: 'Trinité-et-Tobago', lengths: [10], example: '8682911234'),
  DialCountry(iso: 'TV', dial: '688', nameEn: 'Tuvalu', nameFr: 'Tuvalu', lengths: [6, 7], example: '901234', primary: true),
  DialCountry(iso: 'TW', dial: '886', nameEn: 'Taiwan', nameFr: 'Taïwan', lengths: [9], example: '912345678', primary: true),
  DialCountry(iso: 'TZ', dial: '255', nameEn: 'Tanzania', nameFr: 'Tanzanie', lengths: [9], example: '621234567', primary: true),
  DialCountry(iso: 'UA', dial: '380', nameEn: 'Ukraine', nameFr: 'Ukraine', lengths: [9], example: '501234567', primary: true),
  DialCountry(iso: 'UG', dial: '256', nameEn: 'Uganda', nameFr: 'Ouganda', lengths: [9], example: '712345678', primary: true),
  DialCountry(iso: 'US', dial: '1', nameEn: 'United States', nameFr: 'États-Unis', lengths: [10], example: '2015550123', primary: true),
  DialCountry(iso: 'UY', dial: '598', nameEn: 'Uruguay', nameFr: 'Uruguay', lengths: [8], example: '94231234', primary: true),
  DialCountry(iso: 'UZ', dial: '998', nameEn: 'Uzbekistan', nameFr: 'Ouzbékistan', lengths: [9], example: '912345678', primary: true),
  DialCountry(iso: 'VA', dial: '39', nameEn: 'Vatican City', nameFr: 'État de la Cité du Vatican', lengths: [9, 10], example: '3123456789'),
  DialCountry(iso: 'VC', dial: '1', nameEn: 'St. Vincent & Grenadines', nameFr: 'Saint-Vincent-et-les Grenadines', lengths: [10], example: '7844301234'),
  DialCountry(iso: 'VE', dial: '58', nameEn: 'Venezuela', nameFr: 'Venezuela', lengths: [10], example: '4121234567', primary: true),
  DialCountry(iso: 'VG', dial: '1', nameEn: 'British Virgin Islands', nameFr: 'Îles Vierges britanniques', lengths: [10], example: '2843001234'),
  DialCountry(iso: 'VI', dial: '1', nameEn: 'U.S. Virgin Islands', nameFr: 'Îles Vierges des États-Unis', lengths: [10], example: '3406421234'),
  DialCountry(iso: 'VN', dial: '84', nameEn: 'Vietnam', nameFr: 'Viêt Nam', lengths: [9], example: '912345678', primary: true),
  DialCountry(iso: 'VU', dial: '678', nameEn: 'Vanuatu', nameFr: 'Vanuatu', lengths: [7], example: '5912345', primary: true),
  DialCountry(iso: 'WF', dial: '681', nameEn: 'Wallis & Futuna', nameFr: 'Wallis-et-Futuna', lengths: [6], example: '821234', primary: true),
  DialCountry(iso: 'WS', dial: '685', nameEn: 'Samoa', nameFr: 'Samoa', lengths: [7, 10], example: '7212345', primary: true),
  DialCountry(iso: 'XK', dial: '383', nameEn: 'Kosovo', nameFr: 'Kosovo', lengths: [8], example: '43201234', primary: true),
  DialCountry(iso: 'YE', dial: '967', nameEn: 'Yemen', nameFr: 'Yémen', lengths: [9], example: '712345678', primary: true),
  DialCountry(iso: 'YT', dial: '262', nameEn: 'Mayotte', nameFr: 'Mayotte', lengths: [9], example: '639012345'),
  DialCountry(iso: 'ZA', dial: '27', nameEn: 'South Africa', nameFr: 'Afrique du Sud', lengths: [5, 6, 7, 8, 9], example: '711234567', primary: true),
  DialCountry(iso: 'ZM', dial: '260', nameEn: 'Zambia', nameFr: 'Zambie', lengths: [9], example: '955123456', primary: true),
  DialCountry(iso: 'ZW', dial: '263', nameEn: 'Zimbabwe', nameFr: 'Zimbabwe', lengths: [9], example: '712345678', primary: true),
  ];

  static DialCountry byIso(String? iso) {
    final code = iso?.toUpperCase();
    for (final country in all) {
      if (country.iso == code) return country;
    }
    return all.firstWhere((item) => item.iso == 'KE');
  }

  /// The phone's own region, so a traveller in France starts on +33.
  static DialCountry deviceDefault() {
    try {
      final code = PlatformDispatcher.instance.locale.countryCode;
      if (code != null && all.any((item) => item.iso == code.toUpperCase())) {
        return byIso(code);
      }
    } catch (_) {}
    return byIso('KE');
  }

  /// Longest dial-code match, preferring the primary region of shared codes.
  static DialCountry? matching(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    DialCountry? found;
    for (final country in all) {
      if (!digits.startsWith(country.dial)) continue;
      if (found == null ||
          country.dial.length > found.dial.length ||
          (country.dial.length == found.dial.length && country.primary && !found.primary)) {
        found = country;
      }
    }
    return found;
  }

  /// Countries whose name, ISO code or dial code matches [query].
  static List<DialCountry> search(String query, {required bool french}) {
    final q = query.trim().toLowerCase().replaceAll('+', '');
    if (q.isEmpty) return all;
    return all
        .where((item) =>
            item.name(french: french).toLowerCase().contains(q) ||
            item.nameEn.toLowerCase().contains(q) ||
            item.iso.toLowerCase() == q ||
            item.dial.startsWith(q))
        .toList();
  }
}

class PhoneParts {
  const PhoneParts(this.country, this.national);
  final DialCountry country;
  final String national;
}

/// Turns a typed number into `+<dial><national>`, or null when it does not fit.
///
/// A number typed with its own international prefix (`+33…` or `0033…`) keeps
/// that prefix even if another country is selected, so a contact abroad can
/// be pasted in directly.
String? toE164(DialCountry country, String raw) {
  final trimmed = raw.trim();
  var digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  final international = trimmed.startsWith('+') || digits.startsWith('00');
  if (digits.startsWith('00')) digits = digits.substring(2);
  var target = country;
  if (international) {
    final other = DialCountry.matching(digits);
    if (other != null) target = other;
  }
  if (digits.startsWith(target.dial) &&
      (international || !target.lengths.contains(digits.length))) {
    digits = digits.substring(target.dial.length);
  }
  // A leading 0 is a national trunk prefix in most countries ("0712…" in Kenya).
  if (digits.startsWith('0') && target.lengths.contains(digits.length - 1)) {
    digits = digits.substring(1);
  }
  if (!target.lengths.contains(digits.length)) return null;
  // Mobile numbers never start with 0 after the dial code, except where the
  // national plan says so; this catches a missing or extra digit.
  if (digits.startsWith('0') && !target.example.startsWith('0')) return null;
  if (digits.length + target.dial.length > 15) return null;
  return '+${target.dial}$digits';
}

/// Splits a stored number back into a country and the national digits.
PhoneParts readPhone(String stored) {
  final country = DialCountry.matching(stored) ?? DialCountry.deviceDefault();
  var digits = stored.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith(country.dial)) digits = digits.substring(country.dial.length);
  return PhoneParts(country, digits);
}
