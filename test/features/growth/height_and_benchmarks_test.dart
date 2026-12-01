import 'dart:convert';
import 'dart:io';

import 'package:easy_farm/features/growth/domain/growth_benchmarks.dart';
import 'package:easy_farm/features/growth/domain/growth_models.dart';
import 'package:easy_farm/features/growth/domain/height.dart';
import 'package:flutter_test/flutter_test.dart';

final benchmarks = GrowthBenchmarks.fromJson(
    jsonDecode(File('assets/data/growth_benchmarks.json').readAsStringSync()) as Map<String, dynamic>);

Planting maize({DateTime? emerged, String? variety}) => Planting(
      id: 'p1',
      cropId: 'maize',
      fieldName: 'Top field',
      plantingDate: DateTime(2026, 11, 1),
      emergenceDate: emerged,
      varietyOther: variety,
    );

void main() {
  group('height formula', () {
    test('height = plant pixels / reference pixels x reference cm', () {
      expect(heightFromPixels(plantPixels: 600, referencePixels: 300, referenceCm: 30), 60);
      expect(heightFromPixels(plantPixels: 297, referencePixels: 297, referenceCm: 29.7), closeTo(29.7, 1e-9));
      expect(heightFromPixels(plantPixels: 150, referencePixels: 400, referenceCm: 30), closeTo(11.25, 1e-9));
    });

    test('uses the straight-line length, so a tilted photo still works', () {
      const h = Handles(
        refBottom: PixelPoint(0, 0),
        refTop: PixelPoint(30, 40), // 50 px
        plantBase: PixelPoint(100, 0),
        plantTop: PixelPoint(160, 80), // 100 px
      );
      expect(heightFromHandles(h, 30), closeTo(60, 1e-9));
    });

    test('no height without a usable reference', () {
      expect(heightFromPixels(plantPixels: 500, referencePixels: 0, referenceCm: 30), isNull);
      expect(heightFromPixels(plantPixels: 500, referencePixels: 5, referenceCm: 30), isNull);
      expect(heightFromPixels(plantPixels: 500, referencePixels: 300, referenceCm: 0), isNull);
    });

    test('result is shown with +/-10%', () {
      const e = HeightEstimate(50);
      expect(e.low, closeTo(45, 1e-9));
      expect(e.high, closeTo(55, 1e-9));
    });

    test('the A4 and ruler references have fixed lengths', () {
      expect(ReferenceKind.ruler30.fixedCm, 30);
      expect(ReferenceKind.a4.fixedCm, 29.7);
      expect(ReferenceKind.custom.fixedCm, isNull);
    });

    test('plant count in 10 m of row -> plants per hectare', () {
      // 34 plants in 10 m at 90 cm rows = 34 / 9 m2 = 37,778 plants/ha.
      expect(plantsPerHa(count: 34, rowSpacingCm: 90), closeTo(37777.8, 0.1));
      expect(plantsPerHa(count: 34, rowSpacingCm: 0), isNull);
    });

    test('average of the plants measured', () {
      expect(averageHeight([14, 16, 18]), 16);
      expect(averageHeight([]), 0);
    });
  });

  group('status bands', () {
    // Maize day 14: 15-20 cm. Slightly behind = down to 20% below 15 cm = 12 cm.
    GrowthStatus s(double cm) => statusFor(cm, 15, 20);

    test('on track inside the range, edges included', () {
      expect(s(15), GrowthStatus.onTrack);
      expect(s(17.5), GrowthStatus.onTrack);
      expect(s(20), GrowthStatus.onTrack);
    });

    test('slightly behind: up to 20% below the minimum', () {
      expect(s(14.9), GrowthStatus.slightlyBehind);
      expect(s(12), GrowthStatus.slightlyBehind);
    });

    test('behind: more than 20% below the minimum', () {
      expect(s(11.9), GrowthStatus.behind);
      expect(s(3), GrowthStatus.behind);
    });

    test('ahead: above the maximum', () {
      expect(s(20.1), GrowthStatus.ahead);
    });

    test('the limit comes from the JSON setting', () {
      expect(benchmarks.settings.slightlyBehindPct, 20);
      expect(statusFor(12.5, 15, 20, slightlyBehindPct: 10), GrowthStatus.behind);
    });
  });

  group('benchmarks', () {
    test('maize 14 days after emergence: 15-20 cm, about 3 leaves', () {
      final e = benchmarks.expectationFor(maize(emerged: DateTime(2026, 11, 8)), DateTime(2026, 11, 22));
      expect(e, isA<ExpectedBand>());
      e as ExpectedBand;
      expect(e.day, 14);
      expect(e.fromPlantingDate, isFalse);
      expect((e.minCm, e.maxCm), (15, 20));
      expect(e.benchmark.leafStage, contains('V3'));
    });

    test('a few days either side still uses the nearest benchmark', () {
      final e = benchmarks.expectationFor(maize(emerged: DateTime(2026, 11, 8)), DateTime(2026, 11, 25));
      expect(e, isA<ExpectedBand>());
      expect(e.day, 17);
    });

    test('far from any benchmark: no comparison rather than a guess', () {
      final e = benchmarks.expectationFor(maize(emerged: DateTime(2026, 11, 8)), DateTime(2026, 12, 20));
      expect(e, isA<NoBenchmark>());
      expect((e as NoBenchmark).reason, NoBenchmarkReason.noDataForDay);
    });

    test('without an emergence date: counted from planting, wider band, flagged', () {
      // Planted 1 Nov + 7 days usual emergence = 8 Nov; 22 Nov is day 14.
      final e = benchmarks.expectationFor(maize(), DateTime(2026, 11, 22));
      expect(e, isA<ExpectedBand>());
      e as ExpectedBand;
      expect(e.fromPlantingDate, isTrue);
      expect(e.day, 14);
      expect(e.minCm, closeTo(15 * 0.85, 1e-9));
      expect(e.maxCm, closeTo(20 * 1.15, 1e-9));
    });

    test('before emergence there is nothing to compare', () {
      final e = benchmarks.expectationFor(maize(emerged: DateTime(2026, 11, 8)), DateTime(2026, 11, 5));
      expect((e as NoBenchmark).reason, NoBenchmarkReason.beforeEmergence);
    });

    test('crops without heights say so and are flagged for an agronomist', () {
      for (final crop in ['wheat', 'soyabeans', 'sugar_beans', 'groundnuts', 'sorghum', 'millet', 'sunflower', 'peas', 'potatoes']) {
        final p = Planting(id: 'x', cropId: crop, fieldName: 'f', plantingDate: DateTime(2026, 11, 1));
        final e = benchmarks.expectationFor(p, DateTime(2026, 11, 20));
        expect((e as NoBenchmark).reason, NoBenchmarkReason.noCropData, reason: crop);
        expect(benchmarks.forCrop(crop).needsReview, isTrue, reason: crop);
      }
    });

    test('maize stage markers: top-dress window 4-6 weeks after emergence', () {
      final stages = benchmarks.stagesFor(maize(emerged: DateTime(2026, 11, 8)));
      final topdress = stages.firstWhere((s) => s.marker.id == 'topdress');
      expect(topdress.from, DateTime(2026, 12, 6));
      expect(topdress.to, DateTime(2026, 12, 20));
      expect(topdress.isCurrent(DateTime(2026, 12, 10)), isTrue);
      expect(topdress.marker.source!.file, 'Seedco.pdf');
      final faw = stages.firstWhere((s) => s.marker.id == 'faw_scouting');
      expect(faw.from, DateTime(2026, 11, 15)); // 2 weeks after planting
    });

    test('mature heights by variety come with their source page', () {
      expect(benchmarks.matureHeightFor('maize', 'SC 403')!.heightCm, 260);
      expect(benchmarks.matureHeightFor('maize', 'SC301')!.heightCm, 220);
      expect(benchmarks.matureHeightFor('soyabeans', 'SC Status')!.heightCm, 88);
      expect(benchmarks.matureHeightFor('sugar_beans', 'SC Bounty')!.heightCm, 46);
      expect(benchmarks.matureHeightFor('maize', 'Unknown'), isNull);
    });

    test('every stage and mature height cites a docs/sources page', () {
      for (final c in benchmarks.crops.values) {
        for (final s in c.stages) {
          expect(s.source, isNotNull, reason: s.id);
        }
        for (final m in c.matureHeights) {
          expect(m.source, isNotNull, reason: m.variety);
        }
      }
    });
  });
}
