/// A farm: where it is and what grows there. Pure Dart.
library;

enum SoilType { sand, clay }

enum AltitudeBand { lowveld, middleveld, highveld }

/// Picks the band from elevation. Defaults (900 m / 1250 m) come from
/// weather_rules.json `altitude_bands`.
AltitudeBand? bandForElevation(double? elevationM, {double lowveldBelow = 900, double highveldAbove = 1250}) {
  if (elevationM == null) return null;
  if (elevationM < lowveldBelow) return AltitudeBand.lowveld;
  if (elevationM > highveldAbove) return AltitudeBand.highveld;
  return AltitudeBand.middleveld;
}

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Farm {
  const Farm({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.district,
    this.elevationM,
    this.irrigated = false,
    this.soil = SoilType.sand,
    this.crops = const {},
  });

  factory Farm.fromJson(Map<String, dynamic> json) => Farm(
        id: json['id'] as String,
        name: json['name'] as String,
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lon'] as num).toDouble(),
        district: json['district'] as String?,
        elevationM: (json['elevation_m'] as num?)?.toDouble(),
        irrigated: json['irrigated'] as bool? ?? false,
        soil: SoilType.values.firstWhere((s) => s.name == json['soil'], orElse: () => SoilType.sand),
        crops: {
          for (final e in ((json['crops'] as Map?) ?? const {}).entries)
            e.key as String: e.value == null ? null : DateTime.parse(e.value as String),
        },
      );

  final String id;
  final String name;

  /// Stored rounded to 2 decimals (about 1 km) — enough for weather, kinder to privacy.
  final double latitude;
  final double longitude;
  final String? district;

  /// From the Open-Meteo response; null until the first forecast arrives.
  final double? elevationM;
  final bool irrigated;
  final SoilType soil;

  /// Crops the farmer follows, with the planting date if known.
  final Map<String, DateTime?> crops;

  Farm copyWith({
    String? name,
    double? latitude,
    double? longitude,
    String? district,
    double? elevationM,
    bool? irrigated,
    SoilType? soil,
    Map<String, DateTime?>? crops,
    bool clearElevation = false,
  }) =>
      Farm(
        id: id,
        name: name ?? this.name,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        district: district ?? this.district,
        elevationM: clearElevation ? null : (elevationM ?? this.elevationM),
        irrigated: irrigated ?? this.irrigated,
        soil: soil ?? this.soil,
        crops: crops ?? this.crops,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lat': latitude,
        'lon': longitude,
        'district': district,
        'elevation_m': elevationM,
        'irrigated': irrigated,
        'soil': soil.name,
        'crops': {for (final e in crops.entries) e.key: e.value == null ? null : _day(e.value!)},
      };
}

/// Rounds a coordinate to 2 decimals (~1 km).
double roundCoord(double v) => (v * 100).roundToDouble() / 100;
