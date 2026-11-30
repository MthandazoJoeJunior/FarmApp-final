import 'dart:convert';
import 'dart:io';

import 'package:easy_farm/data/models/crop.dart';
import 'package:easy_farm/features/farm/domain/farm.dart';
import 'package:easy_farm/features/seeds/domain/seed_recommender.dart';
import 'package:easy_farm/features/seeds/domain/seed_variety.dart';
import 'package:flutter_test/flutter_test.dart';

final raw = jsonDecode(File('assets/data/seed_varieties.json').readAsStringSync()) as Map<String, dynamic>;
final catalog = SeedCatalog.fromJson(raw);
final recommender = SeedRecommender(catalog);
const seasonEndIII = (month: 4, day: 30);
const seasonEndIV = (month: 4, day: 15);

int series(SeedVariety v) => int.parse(v.name.replaceAll(RegExp(r'[^0-9]'), '')) ~/ 100;
bool isSeedCoMaize(SeedVariety v) => v.cropId == 'maize' && v.company == 'Seed Co';

void main() {
  group('catalogue', () {
    test('every entry has a source_url and a last-checked date', () {
      for (final v in raw['varieties'] as List) {
        expect((v['source_url'] as String?)?.startsWith('https://'), isTrue, reason: v['id'] as String);
        expect(v['last_verified'], isNotNull);
      }
    });

    test('disease ids exist in crops.json', () {
      final crops = CropCatalog.fromJson(jsonDecode(File('assets/data/crops.json').readAsStringSync()) as Map<String, dynamic>);
      for (final v in catalog.varieties) {
        final known = crops.byId(v.cropId)!.diseases.map((d) => d.id).toSet();
        for (final d in v.diseaseIds) {
          expect(known, contains(d), reason: '${v.id}: $d');
        }
      }
    });

    test('maize disease table: SC 301 and SC 513 as printed', () {
      final sc301 = catalog.byId('maize_sc_301')!;
      expect(sc301.diseaseTolerance['grey_leaf_spot'], DiseaseLevel.moderatelyTolerant);
      expect(sc301.diseaseTolerance['maize_streak_virus'], DiseaseLevel.tolerant);
      expect(sc301.diseaseTolerance['cob_rots'], DiseaseLevel.tolerant);
      final sc513 = catalog.byId('maize_sc_513')!;
      expect(sc513.diseaseTolerance['grey_leaf_spot'], DiseaseLevel.tolerant);
      expect(sc513.diseaseTolerance['maize_streak_virus'], DiseaseLevel.moderatelyTolerant);
    });

    test('no variety claims tolerance to MCMV or maize lethal necrosis', () {
      for (final v in catalog.varieties) {
        expect(v.diseaseIds, isNot(contains('maize_chlorotic_mottle_virus')));
        expect(v.diseaseIds, isNot(contains('maize_lethal_necrosis')));
      }
    });

    test('Seed Co maize maturity group and animal follow the series', () {
      const expected = {3: ('ultra_early', 'tsuro'), 4: ('very_early', 'tsoko'), 5: ('early', 'mbizi'), 6: ('medium', 'shumba'), 7: ('late', 'nzou')};
      for (final v in catalog.varieties.where(isSeedCoMaize)) {
        expect(v.maturityGroup!.key, expected[series(v)]!.$1, reason: v.name);
        expect(v.animal, expected[series(v)]!.$2, reason: v.name);
      }
    });

    test('population table: 400-series at 5 t/ha is 44,000; late column at 4 t/ha is 49,000', () {
      final t = catalog.populationTable;
      expect(t.targetFor(catalog.byId('maize_sc_419')!, 5), 44000);
      expect(t.targetFor(catalog.byId('maize_sc_301')!, 5), 44000, reason: 'ultra-early uses the ultra & very early column');
      expect(t.targetFor(catalog.byId('maize_sc_727')!, 4), 49000);
      expect(t.targetFor(catalog.byId('maize_sc_727')!, 10), isNull, reason: 'blank in the printed table');
      expect(t.targetFor(catalog.byId('maize_sc_555')!, 5), isNull, reason: 'early group has two columns and SC 555 is not named');
    });

    test('soyabean days depend on the altitude band; "not recommended" is respected', () {
      final serenade = catalog.byId('soyabeans_sc_serenade')!;
      expect(recommender.daysFor(serenade, AltitudeBand.highveld)!.max, 128);
      expect(recommender.daysFor(serenade, AltitudeBand.middleveld)!.max, 122);
      expect(recommender.daysFor(serenade, AltitudeBand.lowveld), isNull);
      final nyanda = catalog.byId('groundnuts_sc_nyanda')!;
      expect(recommender.daysFor(nyanda, AltitudeBand.lowveld).toString(), '85–95');
    });
  });

  group('recommendations (acceptance)', () {
    test('Region IV dryland maize never returns a 600- or 700-series variety', () {
      for (final outlook in [-40.0, 0.0, 40.0]) {
        for (final date in [DateTime(2026, 10, 20), DateTime(2026, 11, 20), DateTime(2026, 12, 20)]) {
          final r = recommender.recommend(SeedQuery(
            cropId: 'maize',
            regionId: 'IV',
            plantingDate: date,
            seasonEnd: seasonEndIV,
            outlookPercent: outlook,
            band: AltitudeBand.middleveld,
          ));
          for (final p in r.all.where((p) => isSeedCoMaize(p.variety))) {
            expect(series(p.variety), lessThan(6), reason: '${p.variety.name} on $date, outlook $outlook');
          }
          expect(r.top, isNotEmpty);
        }
      }
    });

    test('late-December planting in Region III prefers 300/400-series', () {
      final r = recommender.recommend(SeedQuery(
        cropId: 'maize',
        regionId: 'III',
        plantingDate: DateTime(2026, 12, 28),
        seasonEnd: seasonEndIII,
        band: AltitudeBand.highveld,
      ));
      expect(r.daysLeft, 123);
      expect(r.top, hasLength(3));
      for (final p in r.top) {
        expect(series(p.variety), lessThanOrEqualTo(4), reason: p.variety.name);
        expect(p.reasons.first.code, ReasonCode.lateStart);
      }
      // Nothing that cannot mature by the end of April.
      for (final p in r.all) {
        if (p.days != null) expect(p.days!.max, lessThanOrEqualTo(123), reason: p.variety.name);
      }
    });

    test('irrigated farms get the irrigated list', () {
      const irrigatedList = {'SC 727', 'SC 719', 'SC 649', 'SC 657', 'SC 661', 'SC 659', 'SC 608'};
      final r = recommender.recommend(const SeedQuery(cropId: 'maize', regionId: 'IV', irrigated: true));
      expect(r.top.map((p) => p.variety.name).toSet().difference(irrigatedList), isEmpty);
      expect({for (final p in r.all) if (p.regionConfirmed) p.variety.name}, irrigatedList);
    });
  });

  group('ranking', () {
    test('a dry outlook ranks drought-tolerant and earlier varieties higher', () {
      SeedQuery q(double outlook) => SeedQuery(
            cropId: 'maize',
            regionId: 'III',
            plantingDate: DateTime(2026, 11, 15),
            seasonEnd: seasonEndIII,
            outlookPercent: outlook,
          );
      final dry = recommender.recommend(q(-30));
      expect(dry.top.first.variety.droughtResilient, isTrue);
      expect(dry.top.first.reasons.any((r) => r.code == ReasonCode.droughtTolerant), isTrue);
      final wet = recommender.recommend(q(30));
      final dryTopDays = dry.top.map((p) => p.days!.max).reduce((a, b) => a + b);
      final wetTopDays = wet.top.map((p) => p.days!.max).reduce((a, b) => a + b);
      expect(wetTopDays, greaterThan(dryTopDays), reason: 'wetter season allows later, higher-yield varieties');
    });

    test('disease of concern ranks tolerant varieties up', () {
      final base = SeedQuery(cropId: 'maize', regionId: 'IIA', plantingDate: DateTime(2026, 11, 10), seasonEnd: (month: 4, day: 30));
      final withGls = SeedQuery(
        cropId: 'maize',
        regionId: 'IIA',
        plantingDate: base.plantingDate,
        seasonEnd: base.seasonEnd,
        diseasesOfConcern: const {'grey_leaf_spot'},
      );
      final r = recommender.recommend(withGls);
      final sc513 = r.all.firstWhere((p) => p.variety.name == 'SC 513');
      expect(sc513.reasons.any((x) => x.code == ReasonCode.diseaseTolerant), isTrue);
      final before = recommender.recommend(base).all.indexWhere((p) => p.variety.name == 'SC 513');
      final after = r.all.indexWhere((p) => p.variety.name == 'SC 513');
      expect(after, lessThanOrEqualTo(before));
    });

    test('ranking ignores company and brand', () {
      final renamed = SeedCatalog.fromJson(jsonDecode(jsonEncode(raw)
          .replaceAll('"company":"Seed Co"', '"company":"Zzz Seeds"')
          .replaceAll('"brand":"Seed Co"', '"brand":"Zzz"')) as Map<String, dynamic>);
      final q = SeedQuery(cropId: 'maize', regionId: 'III', plantingDate: DateTime(2026, 11, 20), seasonEnd: seasonEndIII, outlookPercent: -20);
      expect(SeedRecommender(renamed).recommend(q).all.map((p) => p.variety.id), recommender.recommend(q).all.map((p) => p.variety.id));
    });

    test('drought-resilient only keeps drought-tolerant or climate-smart varieties', () {
      final r = recommender.recommend(const SeedQuery(cropId: 'maize', regionId: 'III', droughtResilientOnly: true));
      expect(r.all, isNotEmpty);
      expect(r.all.every((p) => p.variety.droughtResilient), isTrue);
    });

    test('inactive varieties (not on the current company list) are never recommended', () {
      final r = recommender.recommend(const SeedQuery(cropId: 'maize', regionId: 'III'));
      expect(r.all.map((p) => p.variety.name), isNot(contains('SC 403')));
    });

    test('maize spread-the-risk plan: earlier and later than the main pick', () {
      final r = recommender.recommend(SeedQuery(cropId: 'maize', regionId: 'III', plantingDate: DateTime(2026, 11, 5), seasonEnd: seasonEndIII));
      final plan = r.spread!;
      expect(plan.earlier!.maturityGroup!.index, lessThan(plan.main.maturityGroup!.index));
      expect(plan.later!.maturityGroup!.index, greaterThan(plan.main.maturityGroup!.index));
    });

    test('too late for every variety: earliest shown with a warning', () {
      final r = recommender.recommend(SeedQuery(cropId: 'maize', regionId: 'V', plantingDate: DateTime(2027, 2, 15), seasonEnd: (month: 3, day: 31)));
      expect(r.noneFit, isTrue);
      expect(r.top.first.reasons.first.code, ReasonCode.noVarietyFits);
      expect(series(r.top.first.variety), 3);
    });

    test('soyabeans: region fit is not published, so picks say so', () {
      final r = recommender.recommend(const SeedQuery(cropId: 'soyabeans', regionId: 'IIA', band: AltitudeBand.lowveld));
      expect(r.top, isNotEmpty);
      expect(r.top.every((p) => !p.regionConfirmed), isTrue);
      expect(r.all.map((p) => p.variety.name), isNot(contains('SC Serenade')), reason: 'not recommended in the lowveld');
    });

    test('crops with no verified varieties return nothing', () {
      expect(recommender.recommend(const SeedQuery(cropId: 'sunflower', regionId: 'III')).top, isEmpty);
      expect(recommender.recommend(const SeedQuery(cropId: 'potatoes', regionId: 'I')).top, isEmpty);
    });
  });
}
