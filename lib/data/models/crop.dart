/// Models for `assets/data/crops.json`. Hand-written `fromJson`, no code generation.
library;

/// Where a fact came from: a file in `docs/sources/` and its PDF page index.
class SourceRef {
  const SourceRef({required this.file, required this.page});

  factory SourceRef.fromJson(Map<String, dynamic> json) =>
      SourceRef(file: json['file'] as String, page: json['page'] as int);

  static SourceRef? maybe(Object? json) =>
      json is Map<String, dynamic> ? SourceRef.fromJson(json) : null;

  final String file;
  final int page;
}

/// One sourced agronomy fact, e.g. a fertiliser rate or a scouting step.
class AgronomyFact {
  const AgronomyFact({
    required this.text,
    required this.source,
    this.min,
    this.max,
    this.unit,
    this.product,
    this.timing,
    this.band,
    this.weekFrom,
    this.weekTo,
    this.condition,
    this.note,
    this.months = const [],
    this.needsAgronomistReview = false,
  });

  factory AgronomyFact.fromJson(Map<String, dynamic> json) => AgronomyFact(
        text: json['text'] as String,
        source: SourceRef.fromJson(json['source'] as Map<String, dynamic>),
        min: json['min'] as num?,
        max: json['max'] as num?,
        unit: json['unit'] as String?,
        product: json['product'] as String?,
        timing: json['timing'] as String?,
        band: json['band'] as String?,
        weekFrom: json['week_from'] as int?,
        weekTo: json['week_to'] as int?,
        condition: json['condition'] as String?,
        note: json['note'] as String?,
        months: [for (final m in (json['months'] as List?) ?? const []) m as int],
        needsAgronomistReview: json['needs_agronomist_review'] as bool? ?? false,
      );

  final String text;
  final SourceRef source;
  final num? min;
  final num? max;
  final String? unit;
  final String? product;
  final String? timing;

  /// Altitude band: `lowveld` (<900 m), `middleveld` (900–1250 m), `highveld` (>1250 m) or `all`.
  final String? band;
  final int? weekFrom;
  final int? weekTo;
  final String? condition;
  final String? note;

  /// Calendar months (1–12) this fact applies to, if any.
  final List<int> months;
  final bool needsAgronomistReview;
}

/// The agronomy fields added from the Seed Co documents. An empty list means
/// the sources do not cover that field yet.
class Agronomy {
  const Agronomy(this.fields);

  factory Agronomy.fromJson(Map<String, dynamic> json) => Agronomy({
        for (final e in json.entries)
          e.key: [
            for (final f in e.value as List) AgronomyFact.fromJson(f as Map<String, dynamic>),
          ],
      });

  static const fieldNames = [
    'soil_ph_range',
    'water_need_mm',
    'planting_window',
    'planting_rain_rule',
    'spacing_cm',
    'seed_rate_kg_ha',
    'target_population_per_ha',
    'basal_fertilizer',
    'top_dressing',
    'critical_stages',
    'weed_free_period',
    'scouting_calendar',
    'harvest_and_storage',
    'planting_months',
  ];

  final Map<String, List<AgronomyFact>> fields;

  List<AgronomyFact> operator [](String field) => fields[field] ?? const [];

  List<AgronomyFact> get soilPhRange => this['soil_ph_range'];
  List<AgronomyFact> get waterNeedMm => this['water_need_mm'];
  List<AgronomyFact> get plantingWindow => this['planting_window'];
  List<AgronomyFact> get plantingRainRule => this['planting_rain_rule'];
  List<AgronomyFact> get spacingCm => this['spacing_cm'];
  List<AgronomyFact> get seedRateKgHa => this['seed_rate_kg_ha'];
  List<AgronomyFact> get targetPopulationPerHa => this['target_population_per_ha'];
  List<AgronomyFact> get basalFertilizer => this['basal_fertilizer'];
  List<AgronomyFact> get topDressing => this['top_dressing'];
  List<AgronomyFact> get criticalStages => this['critical_stages'];
  List<AgronomyFact> get weedFreePeriod => this['weed_free_period'];
  List<AgronomyFact> get scoutingCalendar => this['scouting_calendar'];
  List<AgronomyFact> get harvestAndStorage => this['harvest_and_storage'];

  /// Facts with structured [AgronomyFact.months] for "what to plant now".
  List<AgronomyFact> get plantingMonths => this['planting_months'];

  /// Months (1–12) in which the crop is normally planted, from all bands.
  Set<int> get plantingMonthSet => {for (final f in plantingMonths) ...f.months};

  bool get isEmpty => fields.values.every((f) => f.isEmpty);
}

class GuideSection {
  const GuideSection({required this.title, required this.body, this.placeholder = false});

  factory GuideSection.fromJson(Map<String, dynamic> json) => GuideSection(
        title: json['title'] as String,
        body: json['body'] as String,
        placeholder: json['placeholder'] as bool? ?? false,
      );

  final String title;
  final String body;

  /// Filler text from the old app (e.g. "Maize is best planted in December" on
  /// every crop). Kept in the data but never shown.
  final bool placeholder;
}

/// A crop guide page as the user sees it: title, picture and expandable sections.
class CropGuide {
  const CropGuide({required this.title, required this.image, required this.sections});

  factory CropGuide.fromJson(Map<String, dynamic> json) => CropGuide(
        title: json['title'] as String,
        image: json['image'] as String,
        sections: [
          for (final s in json['sections'] as List) GuideSection.fromJson(s as Map<String, dynamic>),
        ],
      );

  final String title;
  final String image;
  final List<GuideSection> sections;

  /// Sections with real content (placeholders removed).
  List<GuideSection> get visibleSections => [for (final s in sections) if (!s.placeholder) s];
}

/// An openly licensed photo of a disease, with its credit.
class DiseaseImage {
  const DiseaseImage({
    required this.asset,
    required this.caption,
    required this.author,
    required this.license,
    required this.sourceUrl,
    this.licenseUrl,
  });

  factory DiseaseImage.fromJson(Map<String, dynamic> j) => DiseaseImage(
        asset: j['asset'] as String,
        caption: j['caption'] as String,
        author: j['author'] as String,
        license: j['license'] as String,
        licenseUrl: j['license_url'] as String?,
        sourceUrl: j['source_url'] as String,
      );

  final String asset;
  final String caption;
  final String author;
  final String license;
  final String? licenseUrl;
  final String sourceUrl;
}

/// What kind of problem a library entry is.
enum ProblemKind { disease, pest, deficiency, disorder }

class Disease {
  const Disease({
    required this.id,
    required this.name,
    this.symptoms,
    this.cause,
    this.treatment,
    this.prevention,
    this.source,
    this.noTolerantVarieties = false,
    this.image,
    this.kind = ProblemKind.disease,
    this.actionNow,
    this.threshold,
    this.noCure = false,
    this.partOf,
    this.symptomTags = const [],
    this.extraSources = const [],
    this.needsReview = false,
    this.note,
  });

  factory Disease.fromJson(Map<String, dynamic> json) => Disease(
        id: json['id'] as String,
        name: json['name'] as String,
        symptoms: json['symptoms'] as String?,
        cause: json['cause'] as String?,
        treatment: json['treatment'] as String?,
        prevention: json['prevention'] as String?,
        source: SourceRef.maybe(json['source']),
        noTolerantVarieties: json['no_tolerant_varieties'] as bool? ?? false,
        image: json['image'] == null ? null : DiseaseImage.fromJson((json['image'] as Map).cast<String, dynamic>()),
        kind: ProblemKind.values.firstWhere((k) => k.name == json['kind'], orElse: () => ProblemKind.disease),
        actionNow: json['action_now'] as String?,
        threshold: json['threshold'] as String?,
        noCure: json['no_cure'] as bool? ?? false,
        partOf: json['part_of'] as String?,
        symptomTags: [for (final t in (json['symptom_tags'] as List?) ?? const []) t as String],
        extraSources: [
          for (final s in (json['extra_sources'] as List?) ?? const []) SourceRef.fromJson((s as Map).cast<String, dynamic>()),
        ],
        needsReview: json['needs_agronomist_review'] as bool? ?? false,
        note: json['note'] as String?,
      );

  final String id;
  final String name;
  final String? symptoms;
  final String? cause;
  final String? treatment;
  final String? prevention;

  /// Null when the entry comes only from the old app text.
  final SourceRef? source;

  /// The source says no variety tolerates this disease (e.g. MCMV, maize lethal necrosis).
  final bool noTolerantVarieties;

  /// Photo of the disease, or null if no openly licensed photo was found.
  final DiseaseImage? image;

  final ProblemKind kind;

  /// Plain first steps without product names (Health check "What to do now").
  final String? actionNow;

  /// When control pays, e.g. "lesions on one third of the leaves before pollination".
  final String? threshold;

  /// Viruses: there is no cure, only vector control, clean seed and tolerant varieties.
  final bool noCure;

  /// Group entry this belongs to (e.g. a single ear rot -> `cob_rots`), used for
  /// variety tolerance ratings that cover the whole group.
  final String? partOf;

  /// Symptoms (ids in assets/data/symptoms.json) for the offline symptom checker.
  final List<String> symptomTags;
  final List<SourceRef> extraSources;
  final bool needsReview;
  final String? note;

  /// [source] plus [extraSources].
  List<SourceRef> get allSources => [?source, ...extraSources];
}

class Crop {
  const Crop({
    required this.id,
    required this.name,
    required this.image,
    required this.generalGuide,
    required this.regionalGuides,
    required this.diseases,
    required this.varieties,
    required this.agronomy,
    required this.needsAgronomistReview,
  });

  factory Crop.fromJson(Map<String, dynamic> json) => Crop(
        id: json['id'] as String,
        name: json['name'] as String,
        image: json['image'] as String,
        generalGuide: CropGuide.fromJson(json['general_guide'] as Map<String, dynamic>),
        regionalGuides: {
          for (final e in (json['regional_guides'] as Map<String, dynamic>).entries)
            e.key: CropGuide.fromJson(e.value as Map<String, dynamic>),
        },
        diseases: [
          for (final d in json['diseases'] as List) Disease.fromJson(d as Map<String, dynamic>),
        ],
        varieties: [
          for (final v in json['varieties'] as List) AgronomyFact.fromJson(v as Map<String, dynamic>),
        ],
        agronomy: Agronomy.fromJson(json['agronomy'] as Map<String, dynamic>),
        needsAgronomistReview: json['needs_agronomist_review'] as bool? ?? false,
      );

  final String id;
  final String name;
  final String image;

  /// The general guide (not linked from any region in the original app).
  final CropGuide generalGuide;

  /// Region-specific guides keyed by guide key (`I`, `II`, `III`, `IV`, `V`).
  final Map<String, CropGuide> regionalGuides;
  final List<Disease> diseases;
  final List<AgronomyFact> varieties;
  final Agronomy agronomy;

  /// True when the Seed Co sources do not cover this crop.
  final bool needsAgronomistReview;

  /// Library entries to list: a group entry (e.g. `cob_rots`) is left out
  /// when its single entries (e.g. each ear rot) are listed.
  List<Disease> get problems {
    final groups = {for (final d in diseases) ?d.partOf};
    return [for (final d in diseases) if (!groups.contains(d.id)) d];
  }

  Disease? problem(String id) {
    for (final d in diseases) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// The guide for a region, falling back to the general guide.
  CropGuide guideFor(String? guideKey) =>
      (guideKey == null ? null : regionalGuides[guideKey]) ?? generalGuide;
}

class SoilAndLime {
  const SoilAndLime({required this.title, required this.facts});

  factory SoilAndLime.fromJson(Map<String, dynamic> json) => SoilAndLime(
        title: json['title'] as String,
        facts: [
          for (final f in json['facts'] as List) AgronomyFact.fromJson(f as Map<String, dynamic>),
        ],
      );

  final String title;
  final List<AgronomyFact> facts;
}

class CropCatalog {
  const CropCatalog({required this.crops, required this.soilAndLime, required this.sources});

  factory CropCatalog.fromJson(Map<String, dynamic> json) => CropCatalog(
        crops: [
          for (final c in json['crops'] as List) Crop.fromJson(c as Map<String, dynamic>),
        ],
        soilAndLime: SoilAndLime.fromJson(json['soil_and_lime'] as Map<String, dynamic>),
        sources: Map<String, String>.from(json['sources'] as Map),
      );

  final List<Crop> crops;
  final SoilAndLime soilAndLime;

  /// File name → document title.
  final Map<String, String> sources;

  Crop? byId(String id) {
    for (final c in crops) {
      if (c.id == id) return c;
    }
    return null;
  }
}
