import 'dart:math' as math;

/// A district from assets/data/districts.json (approximate centre, main natural region).
class District {
  const District({
    required this.name,
    required this.province,
    required this.latitude,
    required this.longitude,
    required this.naturalRegion,
  });

  factory District.fromJson(Map<String, dynamic> j) => District(
        name: j['name'] as String,
        province: j['province'] as String,
        latitude: (j['lat'] as num).toDouble(),
        longitude: (j['lon'] as num).toDouble(),
        naturalRegion: j['natural_region'] as String,
      );

  final String name;
  final String province;
  final double latitude;
  final double longitude;

  /// Main natural region id (I, IIA, IIB, III, IV, V). A suggestion only.
  final String naturalRegion;
}

/// Great-circle distance in km.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// Nearest district centre to a point, or null if [districts] is empty.
District? nearestDistrict(List<District> districts, double lat, double lon) {
  District? best;
  var bestKm = double.infinity;
  for (final d in districts) {
    final km = distanceKm(lat, lon, d.latitude, d.longitude);
    if (km < bestKm) {
      bestKm = km;
      best = d;
    }
  }
  return best;
}
