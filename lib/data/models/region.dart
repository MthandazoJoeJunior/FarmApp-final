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
}

class ProvinceEstimate {
  const ProvinceEstimate({required this.name, required this.regionId});

  factory ProvinceEstimate.fromJson(Map<String, dynamic> json) =>
      ProvinceEstimate(name: json['name'] as String, regionId: json['region_id'] as String);

  final String name;
  final String regionId;
}

class RegionCatalog {
  const RegionCatalog({required this.regions, required this.provinces});

  factory RegionCatalog.fromJson(Map<String, dynamic> json) => RegionCatalog(
        regions: [
          for (final r in json['regions'] as List) Region.fromJson(r as Map<String, dynamic>),
        ],
        provinces: [
          for (final p in (json['province_estimates'] as Map<String, dynamic>)['provinces'] as List)
            ProvinceEstimate.fromJson(p as Map<String, dynamic>),
        ],
      );

  final List<Region> regions;
  final List<ProvinceEstimate> provinces;

  Region? byId(String id) {
    for (final r in regions) {
      if (r.id == id) return r;
    }
    return null;
  }

  Region? byCode(String code) {
    for (final r in regions) {
      if (r.code == code) return r;
    }
    return null;
  }

  Region? estimateForProvince(String province) {
    for (final p in provinces) {
      if (p.name == province) return byId(p.regionId);
    }
    return null;
  }
}
