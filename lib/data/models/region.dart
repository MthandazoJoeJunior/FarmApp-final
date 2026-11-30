/// Models for `assets/data/regions.json`.
library;

class RegionRecommendation {
  const RegionRecommendation({required this.cropId, required this.cardImage});

  factory RegionRecommendation.fromJson(Map<String, dynamic> json) => RegionRecommendation(
        cropId: json['crop_id'] as String,
        cardImage: json['card_image'] as String,
      );

  final String cropId;
  final String cardImage;
}

/// A natural (agro-ecological) region: I, IIA, IIB, III, IV or V.
class Region {
  const Region({
    required this.id,
    required this.code,
    required this.label,
    required this.rainfallMinMm,
    required this.rainfallMaxMm,
    required this.description,
    required this.guideKey,
    required this.recommendations,
    this.seasonEnd,
  });

  factory Region.fromJson(Map<String, dynamic> json) {
    final rain = json['rainfall_mm'] as Map<String, dynamic>;
    return Region(
      id: json['id'] as String,
      code: json['code'] as String,
      label: json['label'] as String,
      rainfallMinMm: rain['min'] as int?,
      rainfallMaxMm: rain['max'] as int?,
      description: json['description'] as String,
      guideKey: json['guide_key'] as String,
      seasonEnd: _monthDay(json['season_end'] as String?),
      recommendations: [
        for (final r in json['recommendations'] as List)
          RegionRecommendation.fromJson(r as Map<String, dynamic>),
      ],
    );
  }

  final String id;

  /// Short code shown in pickers, e.g. `2A`.
  final String code;

  /// Heading on the region screen, e.g. `Region 2` (IIA and IIB share it).
  final String label;
  final int? rainfallMinMm;
  final int? rainfallMaxMm;
  final String description;

  /// Which regional crop guide to show (`II` for both IIA and IIB).
  final String guideKey;
  final List<RegionRecommendation> recommendations;

  /// Typical end of the dryland season (regions.json season_end). Starting value; needs review.
  final ({int month, int day})? seasonEnd;

  static ({int month, int day})? _monthDay(String? s) {
    if (s == null) return null;
    final p = s.split('-');
    return (month: int.parse(p[0]), day: int.parse(p[1]));
  }
}

/// A province and the natural regions found inside it.
///
/// A province spans several regions, so this never picks one region for the
/// farmer: it narrows the choice. Needs agronomist review (see regions.json).
class Province {
  const Province({required this.name, required this.regionIds});

  factory Province.fromJson(Map<String, dynamic> json) => Province(
        name: json['name'] as String,
        regionIds: [for (final id in json['region_ids'] as List) id as String],
      );

  final String name;
  final List<String> regionIds;
}

class RegionCatalog {
  const RegionCatalog({required this.regions, required this.provinces});

  factory RegionCatalog.fromJson(Map<String, dynamic> json) => RegionCatalog(
        regions: [
          for (final r in json['regions'] as List) Region.fromJson(r as Map<String, dynamic>),
        ],
        provinces: [
          for (final p in (json['provinces'] as Map<String, dynamic>)['list'] as List)
            Province.fromJson(p as Map<String, dynamic>),
        ],
      );

  final List<Region> regions;
  final List<Province> provinces;

  Region? byId(String id) {
    for (final r in regions) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// The regions found in [provinceName], in catalogue order. Empty if unknown.
  List<Region> regionsInProvince(String provinceName) {
    for (final p in provinces) {
      if (p.name == provinceName) {
        return [for (final r in regions) if (p.regionIds.contains(r.id)) r];
      }
    }
    return const [];
  }
}
