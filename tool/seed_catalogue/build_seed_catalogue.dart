// Builds assets/data/seed_varieties.json and docs/SEED_DATA_TODO.md.
//
//   dart run tool/seed_catalogue/build_seed_catalogue.dart
//
// Rule: never invent a variety, yield figure or region fit. Unknown = null,
// and every null or doubtful value is listed in SEED_DATA_TODO.md.
// Web sources were read on 2026-11-30. Document pages are PDF page numbers
// in docs/sources/.
import 'dart:convert';
import 'dart:io';

const checked = '2026-11-30';

// ---- source URLs ----
const scMaize = 'https://www.seedcogroup.com/zw/fieldcrops/maize/';
const scClimate = 'https://www.seedcogroup.com/zw/fieldcrops/climate-smart-varieties/';
const scSoya = 'https://www.seedcogroup.com/zw/fieldcrops/farmers-hub/soya/';
const scGroundnuts = 'https://www.seedcogroup.com/zw/fieldcrops/farmers-hub/groundnuts/';
const scWheat = 'https://www.seedcogroup.com/zw/fieldcrops/farmers-hub/wheat/';
const scWheatBrochure = 'https://www.seedcogroup.com/zw/fieldcrops/wp-content/uploads/2026/03/Seed-Co-Wheat-Brochure-2026.pdf';
const scSorghum = 'https://www.seedcogroup.com/zw/fieldcrops/farmers-hub/sorghum/';
const scSugarBeans = 'https://www.seedcogroup.com/zw/fieldcrops/farmers-hub/sugar-beans/';
const scSugarBeanManual = 'https://www.seedcogroup.com/zw/fieldcrops/wp-content/uploads/2022/05/Sugar-Bean-Production-Manual.pdf';
const scGrowersGuides = 'https://www.seedcogroup.com/zw/fieldcrops/farmers-hub/growers-guide/';
const cimmyt2020 = 'https://repository.cimmyt.org/server/api/core/bitstreams/cb9456a8-07e1-404e-81eb-dd77da1ced22/content';
const newsdayValley2026 =
    'https://www.newsday.co.zw/news/article/200051275/the-global-dna-behind-the-local-harvest-valley-seeds-five-year-strategic-leap';
const manicaPostK2 = 'https://www.pressreader.com/zimbabwe/the-manica-post/20220422/281694028334374';

// ---- document sources ----
const fg = 'Agronomy-Manual.pdf'; // Farmers Guide – Grain Crops
const mgg = 'Seedco.pdf'; // Maize Growers Guide
const mdg = 'Maize Disease.pdf';
const sbm = 'Sugar beans.pdf';
const wvb = 'wheat 2.pdf';

Map<String, dynamic> doc(String file, int page, String what) => {'file': file, 'page': page, 'what': what};
Map<String, dynamic> web(String url, String what) => {'url': url, 'what': what};

final todo = <String>[];

const allRegions = ['I', 'IIA', 'IIB', 'III', 'IV', 'V'];
const seedCoIrrigatedMaize = ['SC 727', 'SC 719', 'SC 649', 'SC 657', 'SC 661', 'SC 659', 'SC 608'];
const highPotential = [...seedCoIrrigatedMaize, 'SC 513', 'SC 529', 'SC 555', 'SC 547'];
const earlyLow = ['SC 513', 'SC 529', 'SC 555', 'SC 547', 'SC 437', 'SC 419', 'SC 402', 'SC 301', 'SC 303'];

/// Seed Co Zimbabwe maize page, read 2026-11-30 (dryland lists per region).
final maizeDryland = <String, List<String>>{
  'I': highPotential,
  'IIA': highPotential,
  'IIB': highPotential,
  'III': [...highPotential, 'SC 437', 'SC 419', 'SC 402', 'SC 301', 'SC 303'],
  'IV': earlyLow,
  'V': earlyLow,
};

/// Disease table, Maize Diseases guide PDF page 59. Leaf blights → northern_corn_leaf_blight.
const diseaseTable = {
  'SC 301': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'T', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'T', 'stalk_rots': 'T'},
  'SC 402': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'MT', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'T', 'stalk_rots': 'T'},
  'SC 403': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'T', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'T', 'stalk_rots': 'T'},
  'SC 513': {'grey_leaf_spot': 'T', 'maize_streak_virus': 'MT', 'northern_corn_leaf_blight': 'T', 'cob_rots': 'MT', 'stalk_rots': 'MT'},
  'SC 529': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'MT', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'MT', 'stalk_rots': 'MT'},
  'SC 533': {'grey_leaf_spot': 'T', 'maize_streak_virus': 'T', 'northern_corn_leaf_blight': 'T', 'cob_rots': 'T', 'stalk_rots': 'T'},
  'SC 608': {'grey_leaf_spot': 'T', 'maize_streak_virus': 'MT', 'northern_corn_leaf_blight': 'T', 'cob_rots': 'T', 'stalk_rots': 'T'},
  // SC 627 is not listed in the maize streak virus row.
  'SC 627': {'grey_leaf_spot': 'T', 'northern_corn_leaf_blight': 'T', 'cob_rots': 'T', 'stalk_rots': 'T'},
  'SC 633': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'T', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'T', 'stalk_rots': 'MT'},
  'SC 637': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'MT', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'T', 'stalk_rots': 'MT'},
  'SC 643': {'grey_leaf_spot': 'T', 'maize_streak_virus': 'T', 'northern_corn_leaf_blight': 'T', 'cob_rots': 'MT', 'stalk_rots': 'T'},
  'SC 719': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'MT', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'MT', 'stalk_rots': 'T'},
  'SC 727': {'grey_leaf_spot': 'MT', 'maize_streak_virus': 'MT', 'northern_corn_leaf_blight': 'MT', 'cob_rots': 'MT', 'stalk_rots': 'MT'},
};

const climateSmart = {'SC 301', 'SC 303', 'SC 419', 'SC 437', 'SC 449', 'SC 555', 'SC 657', 'SC 659', 'SC 719', 'SC 727'};
const droughtTolerantSite = {'SC 555', 'SC 657', 'SC 659', 'SC 719', 'SC 727'};

String idOf(String name) => name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');

Map<String, dynamic> variety({
  required String crop,
  required String name,
  required String? company,
  String? brand,
  String? maturityGroup,
  int? daysMin,
  int? daysMax,
  String? daysNote,
  Map<String, dynamic>? byBand,
  List<String>? dryland,
  List<String>? irrigated,
  String? drought,
  String? heat,
  Map<String, String> diseases = const {},
  num? yieldT,
  String? yieldNote,
  Map<String, num>? seedRate,
  int? population,
  String? growthHabit,
  String? animal,
  bool climate = false,
  String? notes,
  required String sourceUrl,
  List<Map<String, dynamic>> sources = const [],
  bool active = true,
  bool review = false,
  List<String> missing = const [],
}) {
  final id = '${crop}_${idOf(name)}';
  if (missing.isNotEmpty) todo.add('- `$id` ($name): ${missing.join('; ')}.');
  return {
    'id': id,
    'crop_id': crop,
    'name': name,
    'company': company,
    'brand': brand,
    'maturity_group': maturityGroup,
    'animal': animal,
    'days_to_maturity_min': daysMin,
    'days_to_maturity_max': daysMax,
    'days_note': daysNote,
    'maturity_by_band': byBand,
    'regions_dryland': dryland,
    'regions_irrigated': irrigated,
    'min_rain_mm': null,
    'max_rain_mm': null,
    'drought_tolerance': drought,
    'heat_tolerance': heat,
    'climate_smart': climate,
    'disease_tolerance': diseases,
    'yield_potential_t_ha': yieldT,
    'yield_note': yieldNote,
    'seed_rate_kg_ha': seedRate,
    'plant_population_per_ha': population,
    'growth_habit': growthHabit,
    'notes': notes,
    'source_url': sourceUrl,
    'sources': sources,
    'last_verified': checked,
    'active': active,
    'needs_review': review || missing.isNotEmpty,
  };
}

String maizeGroup(String name) {
  final series = int.parse(name.replaceAll(RegExp(r'[^0-9]'), '')) ~/ 100;
  return const {3: 'ultra_early', 4: 'very_early', 5: 'early', 6: 'medium', 7: 'late'}[series]!;
}

const animals = {'ultra_early': 'tsuro', 'very_early': 'tsoko', 'early': 'mbizi', 'medium': 'shumba', 'late': 'nzou'};

List<Map<String, dynamic>> maize() {
  // Per-hybrid facts from the Farmers Guide product pages (PDF pages 76–91, at 1,300 m).
  final facts = <String, Map<String, dynamic>>{
    'SC 301': {
      'daysMax': 110,
      'yield': 10,
      'drought': 'high',
      'heat': 'high',
      'notes': 'Ultra-early: under 110 days to physiological maturity at 1,300 m. Up to 10 t/ha at 53,000 plants/ha. '
          'Recommended for low-potential, marginal rainfall areas (Regions IV and V) and for very early or late '
          'planting in high-potential areas. Excellent cob rot tolerance; hard dent white grain.',
      'src': doc(fg, 76, 'SC 301 product description'),
    },
    'SC 403': {
      'daysMin': 119,
      'daysMax': 127,
      'yield': 9,
      'drought': 'high',
      'heat': 'high',
      'notes': '119–127 days at 1,300 m. Up to 9 t/ha. Outstanding maize streak and mottle virus tolerance. '
          'Good short-season option for green mealies and recommended for irrigated winter maize. Up to 60,000 plants/ha.',
      'src': doc(fg, 76, 'SC 403 product description'),
    },
    'SC 513': {
      'daysMax': 137,
      'yield': 10,
      'drought': 'high',
      'notes': 'Reaches physiological maturity in 137 days at 1,300 m. Up to 10 t/ha. Excellent grey leaf spot tolerance, '
          'moderate maize streak virus tolerance. Good for green mealies. Farmer guide recommends Regions 2, 3 and 4.',
      'src': doc(fg, 76, 'SC 513 product description'),
    },
    'SC 529': {
      'daysMax': 135,
      'yield': 13,
      'notes': '135 days at 1,300 m. Up to 13 t/ha. Up to 60,000 plants/ha. Suited to short rotations such as maize–wheat. '
          'Farmer guide recommends Natural Regions II, III and IV.',
      'src': doc(fg, 77, 'SC 529 product description'),
    },
    'SC 608': {
      'notes': 'Medium-maturity yellow maize hybrid; farmers\' choice for livestock feed. Good heat and drought tolerance.',
      'src': doc(fg, 85, 'SC 608 (yellow) product description'),
    },
    'SC 719': {
      'daysMin': 148,
      'daysMax': 155,
      'notes': 'Late maturing, 148–155 days. First choice for irrigated and high-potential environments.',
      'src': doc(fg, 87, 'SC 719 maturity (side column)'),
      'review': 'days read from a partly scrambled page; check printed page',
    },
    'SC 727': {
      'daysMin': 155,
      'daysMax': 160,
      'notes': 'Late maturing, 155–160 days. Highest-yielding late hybrid in Seed Co\'s range; dryland and irrigated.',
      'src': doc(fg, 91, 'SC 727 maturity (side column)'),
      'review': 'days read from a partly scrambled page; check printed page',
    },
  };

  final onSite = {...maizeDryland.values.expand((e) => e), ...seedCoIrrigatedMaize};
  final docOnly = ['SC 403', 'SC 533', 'SC 627', 'SC 633', 'SC 637', 'SC 643'];
  final names = {...onSite, ...docOnly, 'SC 449'}.toList()
    ..sort((a, b) => int.parse(a.substring(3)).compareTo(int.parse(b.substring(3))));

  return [
    for (final n in names)
      () {
        final f = facts[n] ?? const {};
        final group = maizeGroup(n);
        final dry = [for (final r in allRegions) if (maizeDryland[r]!.contains(n)) r];
        final irr = seedCoIrrigatedMaize.contains(n) ? allRegions : <String>[];
        final current = onSite.contains(n) || n == 'SC 449';
        final missing = <String>[
          if (f['daysMax'] == null) 'days to maturity not in sources (group range used)',
          if (f['yield'] == null) 'yield potential not confirmed',
          if (!current) 'not on Seed Co Zimbabwe maize page (2026-11-30) — check if still sold',
          if (n == 'SC 449') 'new very-early hybrid named on the climate-smart page; region lists, days and yield not published yet',
          if (f['review'] != null) f['review'] as String,
        ];
        return variety(
          crop: 'maize',
          name: n,
          company: 'Seed Co',
          brand: 'Seed Co',
          maturityGroup: group,
          animal: animals[group],
          daysMin: f['daysMin'] as int?,
          daysMax: f['daysMax'] as int?,
          daysNote: f['daysMax'] == null ? null : 'at about 1,300 m; longer at higher, cooler sites',
          dryland: current && n != 'SC 449' ? dry : null,
          irrigated: current && n != 'SC 449' ? irr : null,
          drought: f['drought'] as String? ?? (droughtTolerantSite.contains(n) ? 'high' : null),
          heat: f['heat'] as String?,
          diseases: diseaseTable[n] ?? const {},
          climate: climateSmart.contains(n),
          yieldT: f['yield'] as num?,
          notes: f['notes'] as String?,
          sourceUrl: current ? scMaize : scGrowersGuides,
          sources: [
            if (current && n != 'SC 449') web(scMaize, 'region lists (dryland/irrigated)'),
            if (climateSmart.contains(n)) web(scClimate, 'climate-smart list'),
            if (diseaseTable.containsKey(n)) doc(mdg, 59, 'disease tolerance table'),
            if (f['src'] != null) f['src'] as Map<String, dynamic>,
            doc(mgg, 8, 'maturity group'),
          ],
          active: current,
          missing: missing,
        );
      }(),
  ];
}

const soyBands = {
  // lowveld / middleveld / highveld days; null = not recommended there. From the Easy Farm brief,
  // matching the Farmers Guide soyabean table (PDF page 36), whose digits do not copy cleanly.
  'SC Serenade': [null, 122, 128],
  'SC Safari': [null, 120, 125],
  'SC Sequel': [120, 125, 128],
  'SC Spike': [126, 130, 140],
  'SC Status': [119, 124, 127],
  'SC Squire': [null, 122, 128],
};

Map<String, dynamic> bands(List<int?> d) => {
      'lowveld': d[0] == null ? 'not_recommended' : {'min': d[0], 'max': d[0]},
      'middleveld': d[1] == null ? 'not_recommended' : {'min': d[1], 'max': d[1]},
      'highveld': d[2] == null ? 'not_recommended' : {'min': d[2], 'max': d[2]},
    };

List<Map<String, dynamic>> soyabeans() {
  const onSite = {'SC Serenade', 'SC Safari', 'SC Status', 'SC Sequel'};
  const determinate = {'SC Status', 'SC Sequel', 'SC Sentinel', 'SC Santa'};
  const all = ['SC Serenade', 'SC Safari', 'SC Status', 'SC Sequel', 'SC Squire', 'SC Saga', 'SC Spike', 'SC Sentinel', 'SC Santa'];
  return [
    for (final n in all)
      variety(
        crop: 'soyabeans',
        name: n,
        company: 'Seed Co',
        brand: 'Seed Co',
        growthHabit: determinate.contains(n) ? 'determinate' : 'indeterminate',
        byBand: soyBands[n] == null ? null : bands(soyBands[n]!),
        // The Seed Co soya page lists these for dryland and irrigated land but not by region.
        dryland: null,
        irrigated: null,
        seedRate: const {'min': 90, 'max': 100},
        notes: [
          if (onSite.contains(n)) 'Listed by Seed Co Zimbabwe for dryland and irrigated land.',
          if (n == 'SC Status') 'Early; fits wheat–soya rotations (Easy Farm brief — confirm on Seed Co material).',
        ].join(' ').trim().isEmpty
            ? null
            : [
                if (onSite.contains(n)) 'Listed by Seed Co Zimbabwe for dryland and irrigated land.',
                if (n == 'SC Status') 'Early; fits wheat–soya rotations (Easy Farm brief — confirm on Seed Co material).',
              ].join(' '),
        sourceUrl: onSite.contains(n) ? scSoya : scGrowersGuides,
        sources: [
          if (onSite.contains(n)) web(scSoya, 'listed for irrigated and dryland'),
          doc(fg, 35, 'growth habit and variety list'),
          if (soyBands.containsKey(n)) doc(fg, 36, 'days to maturity by altitude band'),
          doc(fg, 36, 'seed rate 90–100 kg/ha'),
        ],
        active: onSite.contains(n),
        missing: [
          'region fit not published by Seed Co (website lists dryland/irrigated only)',
          'yield potential not confirmed',
          if (soyBands.containsKey(n)) 'days by band from the brief; PDF page 36 digits are scrambled — check printed table',
          if (!onSite.contains(n)) 'not on Seed Co Zimbabwe soya page (2026-11-30) — check if still sold',
        ],
      ),
  ];
}

List<Map<String, dynamic>> others() => [
      // ---- Groundnuts ----
      for (final n in ['Nyanda', 'Mwenje'])
        variety(
          crop: 'groundnuts',
          name: 'SC $n',
          company: 'Seed Co',
          brand: 'Seed Co',
          maturityGroup: 'early',
          byBand: {
            'lowveld': {'min': 85, 'max': 95},
            'middleveld': {'min': 95, 'max': 105},
            'highveld': {'min': 105, 'max': 115},
          },
          dryland: null,
          irrigated: null,
          seedRate: const {'min': 100, 'max': 100},
          notes: 'Short-season Valencia type, tan seed; edible nuts and peanut butter.',
          sourceUrl: scGroundnuts,
          sources: [web(scGroundnuts, 'listed for irrigated and dryland'), doc(fg, 41, 'days by altitude band, type, seed rate')],
          missing: ['region fit not published', 'yield per variety unclear on PDF page 41 (1 and 1.3 t/ha appear) — confirm'],
        ),

      // ---- Wheat (winter, irrigated) ----
      for (final w in [
        ['SC W9101', 8, 145, 150, 'Good leaf rust resistance. White grain.', false],
        ['SC Serena', 10.3, 145, 150, 'Good leaf rust resistance. White grain.', true],
        ['SC Select', 10.1, 135, 140, 'Good leaf rust resistance. White grain.', true],
        ['SC W9104', 10.5, 145, 150, 'Good resistance to yellow and leaf rust. Red grain; consistently white flour.', false],
        ['SC Nduna', 10, 135, 140, 'Moderate leaf rust resistance. White grain.', true],
      ])
        variety(
          crop: 'wheat',
          name: w[0] as String,
          company: 'Seed Co',
          brand: 'Seed Co',
          maturityGroup: (w[2] as int) < 145 ? 'early' : 'medium',
          daysMin: w[2] as int,
          daysMax: w[3] as int,
          dryland: const [],
          irrigated: allRegions,
          yieldT: w[1] as num,
          yieldNote: 'yield potential',
          seedRate: const {'min': 120, 'max': 140},
          notes: '${w[4]} Adapted to all wheat-growing areas (winter, irrigated).',
          sourceUrl: (w[5] as bool) ? scWheat : scWheatBrochure,
          sources: [
            if (w[5] as bool) web(scWheat, 'listed for irrigated land'),
            web(scWheatBrochure, 'Seed Co wheat brochure 2026'),
            doc(wvb, 2, 'yield, maturity, disease, adaptation, seed rate'),
          ],
          missing: [
            'regions_irrigated set to all regions from "all wheat-growing areas" — confirm',
            if (!(w[5] as bool)) 'in the wheat brochure but not on the Seed Co wheat web page',
          ],
        ),
      for (final n in ['SC Sekuru', 'SC Smart', 'SC Stallion', 'SC Sky'])
        variety(
          crop: 'wheat',
          name: n,
          company: 'Seed Co',
          brand: 'Seed Co',
          notes: 'Listed as a current variety in the Seed Co Farmers Guide.',
          sourceUrl: scGrowersGuides,
          sources: [doc(fg, 46, 'wheat variety list')],
          active: false,
          missing: ['not on the Seed Co wheat page or 2026 brochure — check if still sold', 'maturity, yield and regions unknown'],
        ),
      variety(
        crop: 'wheat',
        name: 'SC Sahai',
        company: 'Seed Co',
        brand: 'Seed Co',
        dryland: null,
        notes: 'Summer, rain-fed wheat planted in mid-summer (around January).',
        sourceUrl: scGrowersGuides,
        sources: [doc(fg, 46, 'SC Sahai summer variety'), doc('wheat.pdf', 2, 'SC Sahai summer variety')],
        active: false,
        missing: ['not on current Seed Co wheat page — check if still sold', 'maturity, yield and regions unknown'],
      ),

      // ---- Sorghum ----
      variety(
        crop: 'sorghum',
        name: 'SC Sila',
        company: 'Seed Co',
        brand: 'Seed Co',
        maturityGroup: 'medium',
        daysMin: 120,
        daysMax: 120,
        dryland: const ['IIA', 'IIB', 'III', 'IV', 'V'],
        irrigated: null,
        drought: 'medium',
        heat: 'medium',
        yieldT: 6,
        population: 200000,
        seedRate: const {'min': 5, 'max': 10},
        notes: 'Medium maturing; food, livestock feed and brewing. Tolerant to most sorghum diseases.',
        sourceUrl: scSorghum,
        sources: [
          web(scSorghum, 'listed for irrigated and dryland'),
          doc(fg, 32, 'medium maturity, up to 6 t/ha, uses, population'),
          web(cimmyt2020, 'about 120 days to harvest; regions 2, 3, 4 and 5; good for heat and drought stress'),
        ],
        missing: [
          'grain colour conflict: Farmers Guide table says white, CIMMYT 2020 brochure says red',
          'population: Farmers Guide sentence (PDF page 32) is ambiguous between 200,000 and 250,000 — 200,000 used per brief',
          '"good for heat and drought stress" mapped to medium tolerance — confirm scale',
        ],
      ),
      variety(
        crop: 'sorghum',
        name: 'SC Smile',
        company: 'Seed Co',
        brand: 'Seed Co',
        maturityGroup: 'early',
        dryland: null,
        irrigated: null,
        drought: 'high',
        heat: 'high',
        yieldT: 6,
        population: 200000,
        seedRate: const {'min': 5, 'max': 10},
        notes: 'Early-maturing open-pollinated variety; brown seed with good brewing qualities; very good for heat and drought stress.',
        sourceUrl: scSorghum,
        sources: [web(scSorghum, 'listed for irrigated and dryland'), doc(fg, 32, 'early, up to 6 t/ha, heat and drought')],
        missing: ['region fit not published', 'days to maturity not readable (PDF page 32 table digits scrambled)'],
      ),
      variety(
        crop: 'sorghum',
        name: 'Macia',
        company: null,
        maturityGroup: 'medium',
        daysMin: 115,
        daysMax: 120,
        dryland: const ['IIA', 'IIB', 'III', 'IV', 'V'],
        drought: 'high',
        population: 250000,
        seedRate: const {'min': 5, 'max': 10},
        notes: 'White-grained open-pollinated variety, very drought tolerant, stays green; excellent milling quality.',
        sourceUrl: cimmyt2020,
        sources: [doc(fg, 32, 'listed with SC Sila and SC Smile; population'), web(cimmyt2020, '115–120 days, regions 2–5, very drought tolerant')],
        missing: ['seed company not named in sources (open-pollinated, several producers)', 'yield potential not given'],
      ),
      variety(
        crop: 'sorghum',
        name: 'SC XH102',
        company: 'Seed Co',
        brand: 'Seed Co',
        notes: 'New red sorghum variety named on Seed Co\'s climate-smart page.',
        sourceUrl: scClimate,
        sources: [web(scClimate, 'new red sorghum variety')],
        missing: ['maturity, yield and regions not published yet'],
      ),

      // ---- Sugar beans ----
      variety(
        crop: 'sugar_beans',
        name: 'SC Bounty',
        company: 'Seed Co',
        brand: 'Seed Co',
        daysMin: 85,
        daysMax: 115,
        dryland: null,
        irrigated: null,
        yieldT: 2,
        yieldNote: 'more than 2 t/ha under good management',
        seedRate: const {'min': 80, 'max': 100},
        growthHabit: 'bushy (about 46 cm)',
        notes: 'Red speckles on pale cream seed; white flowers; good tolerance to important bean diseases.',
        sourceUrl: scSugarBeans,
        sources: [web(scSugarBeans, 'listed for irrigated and dryland'), web(scSugarBeanManual, 'Sugar Bean Production Manual'), doc(sbm, 2, 'variety descriptors'), doc(sbm, 8, 'seed rate')],
        missing: ['region fit not published'],
      ),
      variety(
        crop: 'sugar_beans',
        name: 'SC Sharp',
        company: 'Seed Co',
        brand: 'Seed Co',
        notes: 'Speckled sugar bean type.',
        sourceUrl: scGrowersGuides,
        sources: [doc(fg, 43, 'speckled types SC Bounty and SC Sharp'), doc(fg, 44, 'spacing table')],
        active: false,
        missing: ['not on Seed Co sugar beans page (2026-11-30) — check if still sold', 'maturity, yield, regions unknown'],
      ),

      // ---- Cowpeas (the app's "Peas" guide) ----
      variety(
        crop: 'peas',
        name: 'IT18',
        company: null,
        notes: 'Improved cowpea cultivar for grain production; matures quickly.',
        sourceUrl: scGrowersGuides,
        sources: [doc(fg, 45, 'improved cultivar IT18')],
        active: false,
        missing: ['seed company and current availability unknown', 'maturity, yield, regions unknown'],
      ),
      variety(
        crop: 'peas',
        name: 'CBC2',
        company: null,
        maturityGroup: 'early',
        daysMin: 70,
        daysMax: 90,
        dryland: const ['IIA', 'IIB', 'III', 'IV', 'V'],
        drought: 'medium',
        notes: 'Cowpea; upright, bushy. Tolerates drought but not waterlogging. Smooth dark reddish-brown grain.',
        sourceUrl: cimmyt2020,
        sources: [web(cimmyt2020, '70–90 days; Region 2, 3, 4 and 5; tolerates drought')],
        missing: ['seed company not named', 'CIMMYT brochure is from 2020 — confirm current availability', '"tolerates drought" mapped to medium — confirm'],
      ),

      // ---- Pearl millet ----
      variety(
        crop: 'millet',
        name: 'Okashana',
        company: null,
        daysMin: 75,
        daysMax: 120,
        dryland: const ['IIA', 'IIB', 'III', 'IV', 'V'],
        drought: 'high',
        notes: 'Pearl millet; very drought tolerant; highly resistant to downy mildew, smut and ergot.',
        sourceUrl: cimmyt2020,
        sources: [web(cimmyt2020, '75–120 days; regions 2, 3, 4 and 5; very drought tolerant')],
        missing: ['seed company not named', 'CIMMYT brochure is from 2020 — confirm current availability'],
      ),

      // ---- Other companies (maize) ----
      variety(
        crop: 'maize',
        name: 'PAN53',
        company: 'Valley Seeds',
        brand: 'Pannar',
        daysMin: 115,
        daysMax: 120,
        dryland: null,
        irrigated: null,
        drought: 'high',
        diseases: const {'maize_streak_virus': 'T', 'grey_leaf_spot': 'T', 'northern_corn_leaf_blight': 'T'},
        notes: 'Drought-tolerant hybrid; white semi-flint; tolerant of acid soils; good husk cover.',
        sourceUrl: cimmyt2020,
        sources: [
          web(cimmyt2020, 'DT hybrid, 115–120 days, good resistance to MSV, GLS, common rust, northern blight'),
          web(newsdayValley2026, 'Valley Seeds continues to produce PAN53'),
        ],
        missing: ['region fit not published', 'yield potential not published', '"good resistance" mapped to T — confirm with Valley Seeds'],
      ),
      for (final v in [
        ['PAN7M-81', 'Pannar'],
        ['P3506W', 'Pioneer'],
        ['PHB30G19', 'Pioneer'],
      ])
        variety(
          crop: 'maize',
          name: v[0],
          company: 'Valley Seeds',
          brand: v[1],
          sourceUrl: newsdayValley2026,
          sources: [web(newsdayValley2026, 'named as a hybrid Valley Seeds continues to produce')],
          missing: ['only the name is confirmed — maturity, yield, regions and disease tolerance need Valley Seeds\' catalogue'],
        ),
      variety(
        crop: 'maize',
        name: 'PGS 65',
        company: 'K2 Seeds',
        brand: 'K2',
        daysMin: 120,
        daysMax: 120,
        dryland: const ['IIA', 'IIB', 'III', 'IV'],
        drought: 'high',
        notes: 'Drought-tolerant semi-flint white hybrid; strong stay-green; good disease resistance including grey leaf spot '
            'and maize streak virus. The company has claimed up to 15 t/ha (Manica Post, 2022), not independently confirmed.',
        sourceUrl: cimmyt2020,
        sources: [web(cimmyt2020, 'DT hybrid, 120 days, regions 2, 3 and 4'), web(manicaPostK2, 'company yield claim')],
        missing: [
          'regions from CIMMYT 2020 brochure ("2, 3 and 4") — confirm with K2 Seeds',
          'yield left empty: only a company claim of 15 t/ha',
          'disease tolerance levels not graded (T/MT) in the source',
        ],
      ),
    ];

void main() {
  final varieties = [...maize(), ...soyabeans(), ...others()];
  for (final v in varieties) {
    if ((v['source_url'] as String?)?.isEmpty ?? true) throw 'missing source_url for ${v['id']}';
  }
  final ids = varieties.map((v) => v['id']).toList();
  if (ids.toSet().length != ids.length) throw 'duplicate ids';

  final catalogue = {
    'schema_version': 1,
    'version': '2026.11.30',
    'notes': 'Seed variety catalogue. Values come only from the cited web pages (read on last_verified) and '
        'docs/sources PDF pages. Unknown values are null; see docs/SEED_DATA_TODO.md. Ranking in the app never '
        'uses company or brand. A newer version can be served by the Easy Farm backend (Prompt 8).',
    'sponsorship': {'any_sponsored': false, 'note': 'Easy Farm is not sponsored by any seed company.'},
    'companies': [
      {
        'name': 'Seed Co',
        'website': 'https://www.seedcogroup.com/zw/fieldcrops/',
        'phone': '+263 242 308881',
        'where_to_buy_url': 'https://www.seedcoonlineshop.com/zw/',
        'agronomist_contact_url': 'https://www.seedcogroup.com/zw/fieldcrops/contact-us/',
        'sponsored': false,
        'source_url': scMaize,
      },
      {
        'name': 'Valley Seeds',
        'brands': ['Pannar', 'Pioneer'],
        'website': null,
        'phone': null,
        'where_to_buy_url': null,
        'agronomist_contact_url': null,
        'sponsored': false,
        'source_url': newsdayValley2026,
      },
      {
        'name': 'K2 Seeds',
        'brands': ['K2'],
        'website': null,
        'phone': null,
        'where_to_buy_url': null,
        'agronomist_contact_url': null,
        'sponsored': false,
        'source_url': manicaPostK2,
      },
    ],
    'maturity_groups': {
      'order': ['ultra_early', 'very_early', 'early', 'medium', 'late'],
      'maize_series': {'300': 'ultra_early', '400': 'very_early', '500': 'early', '600': 'medium', '700': 'late'},
      'maize_animals': {
        'tsuro': {'group': 'ultra_early', 'english': 'hare', 'emoji': '🐇'},
        'tsoko': {'group': 'very_early', 'english': 'monkey', 'emoji': '🐒'},
        'mbizi': {'group': 'early', 'english': 'zebra', 'emoji': '🦓'},
        'shumba': {'group': 'medium', 'english': 'lion', 'emoji': '🦁'},
        'nzou': {'group': 'late', 'english': 'elephant', 'emoji': '🐘'},
      },
      'maize_animals_source': doc(mgg, 14, 'Seed Co uses animal symbols for maturity groups (table not in PDF text; names from the brief)'),
      // Fallback days when a variety's own days are unknown.
      'maize_group_days': {
        'ultra_early': {'min': 90, 'max': 120, 'source': web(scClimate, 'ultra-early and very early: 90 to 120 days')},
        'very_early': {'min': 90, 'max': 120, 'source': web(scClimate, 'ultra-early and very early: 90 to 120 days')},
        'early': {'min': 120, 'max': 140, 'source': doc(mgg, 14, 'early hybrids 120–140 days')},
        'medium': {'min': 141, 'max': 155, 'source': doc(mgg, 14, 'medium to late hybrids 141–155 days')},
        'late': {'min': 141, 'max': 155, 'source': doc(mgg, 14, 'medium to late hybrids 141–155 days')},
      },
    },
    'maize_population_table': {
      'source': doc(mgg, 8, 'plant population (plants/ha) by hybrid group and expected yield (t/ha)'),
      'columns': [
        {'id': 'ultra_very_early', 'label': 'Ultra & very early', 'hybrids': ['SC 403', 'SC 417', 'SC 419', 'SC 402'], 'groups': ['ultra_early', 'very_early']},
        {'id': 'early_a', 'label': 'Early', 'hybrids': ['SC 513', 'SC 529'], 'groups': []},
        {'id': 'early_b', 'label': 'Early', 'hybrids': ['SC 533', 'SC 537'], 'groups': []},
        {'id': 'medium_a', 'label': 'Medium', 'hybrids': ['SC 637', 'SC 627', 'SC 649', 'SC 643'], 'groups': []},
        {'id': 'medium_b', 'label': 'Medium', 'hybrids': ['SC 608', 'SC 633'], 'groups': []},
        {'id': 'late', 'label': 'Late', 'hybrids': ['SC 719', 'SC 727'], 'groups': ['late']},
      ],
      // Expected yield (t/ha) -> population per column (null = blank in the table).
      'rows': {
        '1': [36000, 32000, 32000, 32000, 36000, 37000],
        '2': [36000, 36000, 36000, 32000, 36000, 40000],
        '3': [40000, 36000, 36000, 36000, 40000, 48000],
        '4': [40000, 40000, 40000, 36000, 40000, 49000],
        '5': [44000, 40000, 40000, 40000, 44000, 50000],
        '6': [44000, 44000, 40000, 44000, 47000, 52000],
        '7': [48000, 44000, 44000, 48000, 48000, 52000],
        '8': [52000, 48000, 48000, 49000, 48000, 55000],
        '9': [56000, 55000, 52000, 50000, 50000, 55000],
        '10': [60000, null, 56000, 55000, 60000, null],
        '11': [null, null, 60000, 55000, 60000, null],
        '12': [null, null, null, 55000, 60000, null],
      },
      'notes': 'Row 12 also says "SC419@60k". Early and medium groups each have two columns; a hybrid not named in the '
          'table only gets a value when its group has a single column (ultra/very early, late).',
    },
    'varieties': varieties,
  };

  File('assets/data/seed_varieties.json').writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(catalogue)}\n');

  final md = StringBuffer()
    ..writeln('# Seed data: values a human must confirm')
    ..writeln()
    ..writeln('Generated by `tool/seed_catalogue/build_seed_catalogue.dart` on $checked. Every item below is either')
    ..writeln('empty (null) in `assets/data/seed_varieties.json` or taken from a source that needs checking.')
    ..writeln('Ask the seed company (or AGRITEX) and update the generator, not the JSON by hand.')
    ..writeln()
    ..writeln('## Catalogue-wide')
    ..writeln()
    ..writeln('- **Varieties in the brief that could not be verified and were NOT added:** SC Saxon and SC Signal (soyabeans).')
    ..writeln('  They are not on Seed Co Zimbabwe\'s soya page (which lists SC Serenade, Safari, Status, Sequel) or in docs/sources.')
    ..writeln('- **Population table:** the brief says "700-series at 10 t/ha = 49,000/ha", but the printed table (Maize')
    ..writeln('  Growers Guide PDF page 8) has 49,000 for the late column at **4 t/ha** and no value at 10 t/ha. Stored as printed.')
    ..writeln('- **Maize animal names** (Tsuro, Tsoko, Mbizi, Shumba, Nzou): the Maize Growers Guide (PDF page 14) says Seed')
    ..writeln('  uses animal symbols, but the table itself is missing from the PDF. Names come from the brief.')
    ..writeln('- **Maize days to maturity** are given at about 1,300 m. The documents say cooler sites take longer but give no')
    ..writeln('  figures per band, so the app shows the 1,300 m figure for every band.')
    ..writeln('- **Regional season ends** in `regions.json` (`season_end`) are starting values, not from the sources.')
    ..writeln('- **Valley Seeds and K2 Seeds:** official website, phone, where-to-buy and agronomist contact not found.')
    ..writeln('  No current catalogue from either company could be checked online.')
    ..writeln('- **Zimbabwe Seed Association (formerly ZSTA) members:** no current member list found online, so no other')
    ..writeln('  companies were added. Executive members reported in the press include Corteva, Klein Karoo, Mukushi Seeds,')
    ..writeln('  Prime Seed Co, Quton, Reapers and Seed Co.')
    ..writeln('- **Sunflower and potatoes:** no verifiable variety data — the app shows "Ask your agro-dealer or AGRITEX officer".')
    ..writeln('- **SC 419:** CIMMYT 2020 says 128 days and Regions 2, 3, 4; Seed Co\'s current page lists it for Regions III, IV, V.')
    ..writeln('  The current Seed Co page is used for region fit; 128 days is not used (group range applies).')
    ..writeln()
    ..writeln('## Per variety')
    ..writeln()
    ..writeAll(todo, '\n')
    ..writeln()
    ..writeln()
    ..writeln('## Crop protection products to review (`assets/data/crop_protection.json`)')
    ..writeln()
    ..writeln('These products appear in docs/sources but are hidden in the app (`do_not_show: true`) until an')
    ..writeln('agronomist checks that they are still registered and allowed in Zimbabwe:')
    ..writeln()
    ..writeln('- **Endosulfan – Thiodan** (sorghum bollworm and stalk borer, Farmers Guide PDF page 33). Endosulfan is')
    ..writeln('  listed for global elimination under the Stockholm Convention.')
    ..writeln('- **Endosulfan – Thionex** (sorghum shoot fly, Farmers Guide p33; sugar bean pests, Sugar beans p15 and')
    ..writeln('  Farmers Guide p61; maize cob-feeding insects, Maize Diseases guide p28, p30, p32, p36).')
    ..writeln('- **Benomyl – Benlate** (groundnut Cercospora, Farmers Guide p56; wheat smut, p60). Withdrawn in many')
    ..writeln('  countries.')
    ..writeln()
    ..writeln('Every entry in crop_protection.json has `registration_confirmed: false`. Trade names are shown only after')
    ..writeln('an agronomist sets it to true. The fall armyworm table (Farmers Guide p65) is printed out of line, so the')
    ..writeln('trade-name pairings marked `trade_name_pairing_checked: false` must be checked against the printed page.');
  File('docs/SEED_DATA_TODO.md').writeAsStringSync(md.toString());
  stdout.writeln('${varieties.length} varieties, ${todo.length} todo items');
}
