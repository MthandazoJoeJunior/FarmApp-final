import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:easy_farm/data/models/crop.dart';
import 'package:easy_farm/features/growth/data/photo_service.dart';
import 'package:easy_farm/features/growth/domain/growth_context.dart';
import 'package:easy_farm/features/growth/domain/growth_models.dart';
import 'package:easy_farm/features/growth/domain/growth_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

final rules = GrowthRules.fromJson(jsonDecode(File('assets/data/growth_rules.json').readAsStringSync()) as Map<String, dynamic>);
final crops = CropCatalog.fromJson(jsonDecode(File('assets/data/crops.json').readAsStringSync()) as Map<String, dynamic>);

Map<String, Object?> facts(String crop, SurveyAnswers answers,
        {GrowthStatus status = GrowthStatus.behind,
        int? dae = 21,
        bool? drySpell,
        String? soil,
        double? target,
        bool? inWindow = true}) =>
    growthFacts(
      cropId: crop,
      answers: answers,
      status: status,
      daysAfterEmergence: dae,
      drySpell: drySpell,
      soilType: soil,
      targetPopulationMin: target,
      inPlantingWindow: inWindow,
    );

List<String> ids(Map<String, Object?> f) => [for (final r in rules.matching(f)) r.id];

/// One case per rule: the facts that should fire it, and a near miss that should not.
final cases = <String, (Map<String, Object?>, Map<String, Object?>)>{
  'fall_armyworm': (
    facts('maize', {'pests': ['faw']}),
    facts('soyabeans', {'pests': ['faw']}),
  ),
  'moisture_stress_dry_spell': (
    facts('maize', {'water': ['wilting']}, drySpell: true),
    facts('maize', {'water': ['wilting']}, drySpell: false),
  ),
  'wheat_moisture_stress': (
    facts('wheat', {'wheat_leaf': 'bluish_spiky'}),
    facts('wheat', {'wheat_leaf': 'dark_soft', 'days_since_irrigation': 8}, soil: 'sand'),
  ),
  'maize_late_weeding': (
    facts('maize', {'first_weeding': 'week6_plus'}),
    facts('maize', {'first_weeding': 'not_yet'}, dae: 28),
  ),
  'heavy_weeds': (
    facts('sorghum', {'weeds': 'heavy'}),
    facts('sorghum', {'weeds': 'some'}),
  ),
  'stalk_borer': (
    facts('maize', {'pests': ['stalk_borer']}),
    facts('maize', {'pests': ['none']}),
  ),
  'soya_nodulation': (
    facts('soyabeans', {'nodules': 'white'}),
    facts('soyabeans', {'nodules': 'pink', 'inoculated': 'yes'}),
  ),
  'nitrogen_no_topdress': (
    facts('maize', {'leaf_colour': ['pale_yellow'], 'top_dressing': 'not_yet'}),
    facts('maize', {'leaf_colour': ['pale_yellow'], 'top_dressing': 'once'}),
  ),
  'maize_nitrogen_sign': (
    facts('maize', {'leaf_colour': ['yellow_v'], 'top_dressing': 'once'}),
    facts('sorghum', {'leaf_colour': ['yellow_v'], 'top_dressing': 'once'}),
  ),
  'poor_germination': (
    facts('maize', {'gaps': 'many', 'seed_source': 'retained'}),
    facts('maize', {'gaps': 'many', 'seed_source': 'certified'}),
  ),
  'low_population': (
    // 25 plants in 10 m at 90 cm = 27,778/ha against 37,000.
    facts('maize', {'count_10m': 25, 'row_spacing_cm': 90}, target: 37000),
    facts('maize', {'count_10m': 34, 'row_spacing_cm': 90}, target: 37000),
  ),
  'phosphorus_low_basal': (
    facts('sugar_beans', {'leaf_colour': ['purple'], 'basal_type': 'none'}),
    facts('sugar_beans', {'leaf_colour': ['purple'], 'basal_type': 'compound', 'basal_amount': 'as_guide'}),
  ),
  'soil_acidity': (
    facts('maize', {'liming': 'never', 'spread': 'whole_field'}),
    facts('maize', {'liming': 'never', 'spread': 'patches'}),
  ),
  'maize_potassium': (
    facts('maize', {'leaf_colour': ['edge_tip']}),
    facts('maize', {'leaf_colour': ['normal']}),
  ),
  'maize_magnesium': (
    facts('maize', {'leaf_colour': ['stripes']}),
    facts('wheat', {'leaf_colour': ['stripes']}),
  ),
  'waterlogging': (
    facts('maize', {'water': ['waterlogged']}),
    facts('maize', {'water': ['none']}),
  ),
  'moisture_stress_wilting': (
    facts('maize', {'water': ['wilting']}),
    facts('maize', {'water': ['crust']}),
  ),
  'soil_crusting': (
    facts('soyabeans', {'water': ['crust']}),
    facts('soyabeans', {'water': ['none']}),
  ),
  'aphids': (
    facts('wheat', {'pests': ['aphids']}),
    facts('wheat', {'pests': ['other']}),
  ),
  'maize_purple': (
    facts('maize', {'leaf_colour': ['purple'], 'basal_type': 'compound'}),
    facts('maize', {'leaf_colour': ['pale_yellow'], 'basal_type': 'compound'}),
  ),
  'deep_planting': (
    facts('maize', {'depth_cm': 8}),
    facts('maize', {'depth_cm': 5}),
  ),
};

/// A JPEG with a GPS position in its EXIF, like a phone camera makes.
Uint8List jpegWithGps(int w, int h) {
  final image = img.Image(width: w, height: h)..clear(img.ColorRgb8(40, 140, 60));
  image.exif.gpsIfd['GPSLatitudeRef'] = img.IfdValueAscii('S');
  image.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational.list([img.Rational(17, 1), img.Rational(49, 1), img.Rational(0, 1)]);
  image.exif.imageIfd['Make'] = img.IfdValueAscii('PhoneCo');
  return img.encodeJpg(image, quality: 95);
}

void main() {
  test('every rule in growth_rules.json has a test case', () {
    expect({for (final r in rules.rules) r.id}, cases.keys.toSet());
  });

  for (final MapEntry(key: id, value: (hit, miss)) in cases.entries) {
    test('rule $id fires on its pattern and not on the near miss', () {
      expect(ids(hit), contains(id));
      expect(ids(miss), isNot(contains(id)));
    });
  }

  test('every rule has a cause, why, what to do now and next season, and a source', () {
    for (final r in rules.rules) {
      expect([r.cause, r.why, r.doNow, r.nextSeason].every((s) => s.trim().isNotEmpty), isTrue, reason: r.id);
      expect(r.sources, isNotEmpty, reason: r.id);
      expect(r.needsReview, isTrue, reason: 'all rules wait for agronomist sign-off: ${r.id}');
    }
  });

  group('diagnosis', () {
    test('shows at most 3 causes, strongest first, one per group', () {
      final f = facts('maize', {
        'pests': ['faw'],
        'weeds': 'heavy',
        'first_weeding': 'week6_plus',
        'leaf_colour': ['yellow_v', 'purple'],
        'top_dressing': 'not_yet',
        'water': ['wilting'],
      }, drySpell: true);
      final d = rules.diagnose(f);
      expect(d, hasLength(3));
      expect([for (final x in d) x.rule.id], ['fall_armyworm', 'maize_late_weeding', 'moisture_stress_dry_spell']);
      // heavy_weeds is in the same group as maize_late_weeding, so it is not repeated.
      expect([for (final x in rules.diagnose(f)) x.rule.group].toSet(), hasLength(3));
    });

    test('nitrogen: the no-top-dressing rule wins over the leaf sign alone', () {
      final d = rules.diagnose(facts('maize', {'leaf_colour': ['yellow_v'], 'top_dressing': 'not_yet'}));
      expect(d.first.rule.id, 'nitrogen_no_topdress');
      expect(d.where((x) => x.rule.group == 'nitrogen'), hasLength(1));
    });

    test('numbers are filled into the text', () {
      final d = rules.diagnose(facts('maize', {'count_10m': 25, 'row_spacing_cm': 90}, target: 37000));
      expect(d.single.why, contains('27,778 plants/ha'));
      expect(d.single.why, contains('37,000 plants/ha'));
    });

    test('after the planting window the gap-fill advice changes', () {
      final a = {'gaps': 'many', 'seed_source': 'retained'};
      expect(rules.diagnose(facts('maize', a)).single.doNow, contains('still inside the planting window'));
      expect(rules.diagnose(facts('maize', a, inWindow: false)).single.doNow, contains('late to fill gaps'));
    });

    test('nothing matched: empty list (the screen then points to a human expert)', () {
      expect(rules.diagnose(facts('maize', {'weeds': 'none', 'leaf_colour': ['normal']})), isEmpty);
    });

    test('a skipped question never fires a rule', () {
      expect(ids(facts('maize', {})), isEmpty);
    });
  });

  group('survey', () {
    List<String> screens(String crop) => [for (final q in rules.surveyFor(crop)) q.id];

    test('about 10 questions, crop-specific ones only for that crop', () {
      expect(screens('maize'), hasLength(10));
      expect(screens('soyabeans'), contains('nodules'));
      expect(screens('maize'), isNot(contains('nodules')));
      expect(screens('wheat'), contains('wheat_look'));
      expect(screens('soyabeans').length, lessThanOrEqualTo(11));
    });

    test('maize-only leaf signs are not offered for other crops', () {
      List<String> leafOptions(String crop) => [
            for (final o in rules.survey.firstWhere((q) => q.id == 'leaves').fields.single.optionsFor(crop)) o.id,
          ];
      expect(leafOptions('maize'), containsAll(['yellow_v', 'edge_tip', 'stripes', 'purple']));
      expect(leafOptions('soyabeans'), isNot(contains('yellow_v')));
    });

    test('every answer the rules test can be given in the survey or is known by the app', () {
      final answerable = {
        for (final q in rules.survey)
          for (final f in q.fields) f.id,
        'crop', 'status', 'dry_spell', 'soil_type', 'irrigated', 'in_planting_window', 'days_after_emergence',
        'weeks_after_emergence', 'population_per_ha', 'population_ratio', 'target_population_min',
      };
      void walk(Condition c, String rule) {
        switch (c) {
          case AllOf(:final conditions) || AnyOf(:final conditions):
            for (final x in conditions) {
              walk(x, rule);
            }
          case Not(:final condition):
            walk(condition, rule);
          case FactTest(:final fact):
            expect(answerable, contains(fact), reason: '$rule tests unknown fact $fact');
        }
      }

      for (final r in rules.rules) {
        walk(r.when, r.id);
      }
    });
  });

  group('target population from crops.json', () {
    final maize = crops.byId('maize')!;

    test('dryland Regions IV-V use 37,000; elsewhere the 36,000 minimum', () {
      expect(targetPopulationMin(maize, regionId: 'IV'), 37000);
      expect(targetPopulationMin(maize, regionId: 'IV', irrigated: true), 36000);
      expect(targetPopulationMin(maize, regionId: 'IIA'), 36000);
    });

    test('crops without a target return null', () {
      expect(targetPopulationMin(crops.byId('groundnuts')!), isNull);
    });
  });

  group('photo preparation', () {
    test('shrinks to 1280 px on the long side and removes GPS and all EXIF', () {
      final raw = jpegWithGps(2000, 1500);
      expect(img.decodeJpgExif(raw)!.gpsIfd.isEmpty, isFalse, reason: 'the test photo must start with GPS');
      final out = preparePhoto(raw)!;
      expect((out.width, out.height), (1280, 960));
      final exif = img.decodeJpgExif(out.bytes);
      expect(exif == null || exif.isEmpty, isTrue);
    });

    test('small photos keep their size; portrait photos shrink by height', () {
      expect((preparePhoto(jpegWithGps(800, 600))!.width), 800);
      final p = preparePhoto(jpegWithGps(1500, 3000))!;
      expect((p.width, p.height), (640, 1280));
    });

    test('not an image -> null', () {
      expect(preparePhoto(Uint8List.fromList([1, 2, 3])), isNull);
    });
  });
}
