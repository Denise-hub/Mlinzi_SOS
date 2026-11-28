class GomaPlace {
  const GomaPlace({
    required this.nameFr,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
  });

  final String nameFr;
  final String nameEn;
  final double latitude;
  final double longitude;

  String label(bool french) => french ? nameFr : nameEn;
}

/// Public places in Goma used as journey destinations, not as a user location.
const gomaPlaces = <GomaPlace>[
  GomaPlace(nameFr: 'Himbi', nameEn: 'Himbi', latitude: -1.6698, longitude: 29.2354),
  GomaPlace(nameFr: 'Birere', nameEn: 'Birere', latitude: -1.6862, longitude: 29.2288),
  GomaPlace(nameFr: 'Katindo', nameEn: 'Katindo', latitude: -1.6744, longitude: 29.2216),
  GomaPlace(nameFr: 'Ndosho', nameEn: 'Ndosho', latitude: -1.6498, longitude: 29.2034),
  GomaPlace(nameFr: 'Les Volcans', nameEn: 'Les Volcans', latitude: -1.6786, longitude: 29.2402),
];

const gomaCenterLat = -1.6792;
const gomaCenterLon = 29.2228;
