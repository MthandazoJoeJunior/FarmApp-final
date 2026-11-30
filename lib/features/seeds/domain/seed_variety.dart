/// Seed catalogue models for `assets/data/seed_varieties.json`. Pure Dart.
library;

import '../../farm/domain/farm.dart';

enum MaturityGroup {
  ultraEarly('ultra_early'),
  veryEarly('very_early'),
  early('early'),
  medium('medium'),
  late('late');

  const MaturityGroup(this.key);
  final String key;

  static MaturityGroup? parse(String? s) {
    for (final g in values) {
      if (g.key == s) return g;
    }
    return null;
  }
}

enum StressTolerance { low, medium, high }

StressTolerance? _tolerance(String? s) => switch (s) {
      'low' => StressTolerance.low,
      'medium' => StressTolerance.medium,
      'high' => StressTolerance.high,
      _ => null,
    };

/// Disease tolerance level from the Maize Diseases guide: T or MT.
enum DiseaseLevel { tolerant, moderatelyTolerant }

class DayRange {
  const DayRange(this.min, this.max);

  factory DayRange.fromJson(Map<String, dynamic> j) =>
      DayRange((j['min'] as num?)?.toInt() ?? (j['max'] as num).toInt(), (j['max'] as num).toInt());

  final int min;
  final int max;

  @override
  String toString() => min == max ? '$max' : '$min–$max';
}

/// A document page or web page a value came from.
class SeedSource {
  const SeedSource({this.url, this.file, this.page, required this.what});

  factory SeedSource.fromJson(Map<String, dynamic> j) => SeedSource(
        url: j['url'] as String?,
        file: j['file'] as String?,
        page: j['page'] as int?,
        what: j['what'] as String? ?? '',
      );

  final String? url;
  final String? file;
  final int? page;
  final String what;
}

class SeedVariety {
  const SeedVariety({
    required this.id,
    required this.cropId,
    required this.name,
    required this.sourceUrl,
    required this.lastVerified,
    this.company,
    this.brand,
    this.maturityGroup,
    this.animal,
    this.daysMin,
    this.daysMax,
    this.daysNote,
    this.daysByBand,
    this.notRecommendedBands = const {},
    this.regionsDryland,
    this.regionsIrrigated,
    this.minRainMm,
    this.maxRainMm,
    this.droughtTolerance,
    this.heatTolerance,
    this.climateSmart = false,
    this.diseaseTolerance = const {},
    this.yieldPotentialTHa,
    this.yieldNote,
    this.seedRateKgHa,
    this.plantPopulationPerHa,
    this.growthHabit,
    this.notes,
    this.sources = const [],
    this.active = true,
    this.needsReview = false,
  });

  factory SeedVariety.fromJson(Map<String, dynamic> j) {
    final bands = (j['maturity_by_band'] as Map?)?.cast<String, dynamic>();
    final byBand = <AltitudeBand, DayRange>{};
    final notRecommended = <AltitudeBand>{};
    if (bands != null) {
      for (final b in AltitudeBand.values) {
        final v = bands[b.name];
        if (v == 'not_recommended') {
          notRecommended.add(b);
        } else if (v is Map) {
          byBand[b] = DayRange.fromJson(v.cast<String, dynamic>());
        }
      }
    }
    List<String>? regions(Object? v) => v == null ? null : [for (final r in v as List) r as String];
    final seedRate = (j['seed_rate_kg_ha'] as Map?)?.cast<String, dynamic>();
    return SeedVariety(
      id: j['id'] as String,
      cropId: j['crop_id'] as String,
      name: j['name'] as String,
      company: j['company'] as String?,
      brand: j['brand'] as String?,
      maturityGroup: MaturityGroup.parse(j['maturity_group'] as String?),
      animal: j['animal'] as String?,
      daysMin: j['days_to_maturity_min'] as int?,
      daysMax: j['days_to_maturity_max'] as int?,
      daysNote: j['days_note'] as String?,
      daysByBand: bands == null ? null : byBand,
      notRecommendedBands: notRecommended,
      regionsDryland: regions(j['regions_dryland']),
      regionsIrrigated: regions(j['regions_irrigated']),
      minRainMm: j['min_rain_mm'] as num?,
      maxRainMm: j['max_rain_mm'] as num?,
      droughtTolerance: _tolerance(j['drought_tolerance'] as String?),
      heatTolerance: _tolerance(j['heat_tolerance'] as String?),
      climateSmart: j['climate_smart'] as bool? ?? false,
      diseaseTolerance: {
        for (final e in ((j['disease_tolerance'] as Map?) ?? const {}).entries)
          e.key as String: e.value == 'T' ? DiseaseLevel.tolerant : DiseaseLevel.moderatelyTolerant,
      },
      yieldPotentialTHa: j['yield_potential_t_ha'] as num?,
      yieldNote: j['yield_note'] as String?,
      seedRateKgHa: seedRate == null ? null : DayRange((seedRate['min'] as num).toInt(), (seedRate['max'] as num).toInt()),
      plantPopulationPerHa: j['plant_population_per_ha'] as int?,
      growthHabit: j['growth_habit'] as String?,
      notes: j['notes'] as String?,
      sourceUrl: j['source_url'] as String,
      sources: [for (final s in (j['sources'] as List?) ?? const []) SeedSource.fromJson((s as Map).cast<String, dynamic>())],
      lastVerified: DateTime.parse(j['last_verified'] as String),
      active: j['active'] as bool? ?? true,
      needsReview: j['needs_review'] as bool? ?? false,
    );
  }

  final String id;
  final String cropId;
  final String name;

  /// Null when the source does not name a seed company (e.g. open-pollinated varieties).
  final String? company;
  final String? brand;
  final MaturityGroup? maturityGroup;

  /// Seed Co maize animal name (tsuro, tsoko, mbizi, shumba, nzou).
  final String? animal;
  final int? daysMin;
  final int? daysMax;
  final String? daysNote;

  /// Days to maturity per altitude band, when the documents give them.
  final Map<AltitudeBand, DayRange>? daysByBand;
  final Set<AltitudeBand> notRecommendedBands;

  /// Null = the source does not say which regions (fit not confirmed).
  final List<String>? regionsDryland;
  final List<String>? regionsIrrigated;
  final num? minRainMm;
  final num? maxRainMm;
  final StressTolerance? droughtTolerance;
  final StressTolerance? heatTolerance;

  /// Named on Seed Co's climate-smart list (early/very early or drought tolerant).
  final bool climateSmart;

  /// Disease id (crops.json) -> tolerance level.
  final Map<String, DiseaseLevel> diseaseTolerance;
  final num? yieldPotentialTHa;
  final String? yieldNote;
  final DayRange? seedRateKgHa;
  final int? plantPopulationPerHa;
  final String? growthHabit;
  final String? notes;
  final String sourceUrl;
  final List<SeedSource> sources;
  final DateTime lastVerified;

  /// False when the variety is not on the company's current list (may be discontinued).
  final bool active;
  final bool needsReview;

  /// Disease ids this variety tolerates (T or MT).
  List<String> get diseaseIds => diseaseTolerance.keys.toList();

  List<String>? regionsFor({required bool irrigated}) => irrigated ? regionsIrrigated : regionsDryland;

  bool get droughtResilient => droughtTolerance == StressTolerance.high || climateSmart;
}

class SeedCompany {
  const SeedCompany({
    required this.name,
    required this.sourceUrl,
    this.website,
    this.phone,
    this.whereToBuyUrl,
    this.agronomistContactUrl,
    this.sponsored = false,
  });

  factory SeedCompany.fromJson(Map<String, dynamic> j) => SeedCompany(
        name: j['name'] as String,
        website: j['website'] as String?,
        phone: j['phone'] as String?,
        whereToBuyUrl: j['where_to_buy_url'] as String?,
        agronomistContactUrl: j['agronomist_contact_url'] as String?,
        sponsored: j['sponsored'] as bool? ?? false,
        sourceUrl: j['source_url'] as String,
      );

  final String name;
  final String? website;
  final String? phone;
  final String? whereToBuyUrl;
  final String? agronomistContactUrl;
  final bool sponsored;
  final String sourceUrl;
}

class MaizeAnimal {
  const MaizeAnimal({required this.key, required this.group, required this.english, required this.emoji});

  final String key;
  final MaturityGroup group;
  final String english;
  final String emoji;

  /// "Tsoko" from "tsoko".
  String get displayName => key[0].toUpperCase() + key.substring(1);
}

/// Maize population (plants/ha) by hybrid group and expected yield (Maize Growers Guide).
class PopulationTable {
  const PopulationTable({required this.columns, required this.rows});

  factory PopulationTable.fromJson(Map<String, dynamic> j) => PopulationTable(
        columns: [
          for (final c in j['columns'] as List)
            (
              hybrids: [for (final h in (c as Map)['hybrids'] as List) h as String],
              groups: {for (final g in c['groups'] as List) MaturityGroup.parse(g as String)!},
            ),
        ],
        rows: {
          for (final e in (j['rows'] as Map).entries)
            int.parse(e.key as String): [for (final v in e.value as List) v as int?],
        },
      );

  final List<({List<String> hybrids, Set<MaturityGroup> groups})> columns;
  final Map<int, List<int?>> rows;

  /// Target plants/ha for [variety] at [yieldTHa]; null if the table has no value.
  int? targetFor(SeedVariety variety, int yieldTHa) {
    var col = columns.indexWhere((c) => c.hybrids.contains(variety.name));
    if (col < 0 && variety.maturityGroup != null) {
      col = columns.indexWhere((c) => c.groups.contains(variety.maturityGroup));
    }
    if (col < 0) return null;
    return rows[yieldTHa.clamp(1, 12)]?[col];
  }
}

class SeedCatalog {
  const SeedCatalog({
    required this.version,
    required this.varieties,
    required this.companies,
    required this.groupDays,
    required this.animals,
    required this.populationTable,
    required this.anySponsored,
  });

  factory SeedCatalog.fromJson(Map<String, dynamic> j) {
    final groups = (j['maturity_groups'] as Map).cast<String, dynamic>();
    return SeedCatalog(
      version: j['version'] as String,
      anySponsored: ((j['sponsorship'] as Map?)?['any_sponsored'] as bool?) ?? false,
      varieties: [for (final v in j['varieties'] as List) SeedVariety.fromJson((v as Map).cast<String, dynamic>())],
      companies: [for (final c in j['companies'] as List) SeedCompany.fromJson((c as Map).cast<String, dynamic>())],
      groupDays: {
        for (final e in (groups['maize_group_days'] as Map).entries)
          MaturityGroup.parse(e.key as String)!: DayRange.fromJson((e.value as Map).cast<String, dynamic>()),
      },
      animals: {
        for (final e in (groups['maize_animals'] as Map).entries)
          e.key as String: MaizeAnimal(
            key: e.key as String,
            group: MaturityGroup.parse((e.value as Map)['group'] as String)!,
            english: e.value['english'] as String,
            emoji: e.value['emoji'] as String,
          ),
      },
      populationTable: PopulationTable.fromJson((j['maize_population_table'] as Map).cast<String, dynamic>()),
    );
  }

  final String version;
  final List<SeedVariety> varieties;
  final List<SeedCompany> companies;

  /// Fallback days per maize maturity group when a hybrid's own days are unknown.
  final Map<MaturityGroup, DayRange> groupDays;
  final Map<String, MaizeAnimal> animals;
  final PopulationTable populationTable;
  final bool anySponsored;

  List<SeedVariety> forCrop(String cropId) => [for (final v in varieties) if (v.cropId == cropId) v];

  SeedVariety? byId(String id) {
    for (final v in varieties) {
      if (v.id == id) return v;
    }
    return null;
  }

  SeedCompany? company(String? name) {
    for (final c in companies) {
      if (c.name == name) return c;
    }
    return null;
  }
}
