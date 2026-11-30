import 'package:flutter_test/flutter_test.dart';
import 'package:easy_farm/features/crop_guides/calculators/farm_calculators.dart';

void main() {
  group('plant population', () {
    // Seedco.pdf p.9 table.
    test('90 x 30 cm, 1 plant per station is about 37,000', () {
      expect(
        plantPopulationPerHa(rowSpacingM: 0.9, stationSpacingM: 0.3, plantsPerStation: 1),
        closeTo(37037, 1),
      );
    });

    test('100 x 50 cm, 2 plants per station is 40,000', () {
      expect(plantPopulationPerHa(rowSpacingM: 1, stationSpacingM: 0.5, plantsPerStation: 2), 40000);
    });

    test('75 x 25 cm, 1 plant per station is 53,333', () {
      expect(
        plantPopulationPerHa(rowSpacingM: 0.75, stationSpacingM: 0.25, plantsPerStation: 1),
        closeTo(53333, 1),
      );
    });

    test('rejects zero spacing', () {
      expect(
        () => plantPopulationPerHa(rowSpacingM: 0, stationSpacingM: 0.3, plantsPerStation: 1),
        throwsArgumentError,
      );
    });
  });

  group('fertiliser conversions', () {
    test('150 kg/ha is 3 bags/ha and 60 kg/acre', () {
      expect(kgPerHaToBagsPerHa(150), 3);
      expect(kgPerHaToKgPerAcre(150), 60);
    });

    test('round trips', () {
      expect(bagsPerHaToKgPerHa(kgPerHaToBagsPerHa(275)), 275);
      expect(kgPerAcreToKgPerHa(kgPerHaToKgPerAcre(275)), 275);
    });
  });

  group('knapsack mix', () {
    // Sugar beans.pdf p.30: 200 L/ha with a 15 L knapsack -> 13.3 knapsacks;
    // 1.5 L/ha label rate -> about 113 mL per knapsack.
    test('worked example from the Sugar Bean manual', () {
      final tanks = knapsacksPerHa(sprayVolumeLPerHa: 200, tankSizeL: 15);
      expect(tanks, closeTo(13.33, 0.01));
      expect(productPerTank(labelRatePerHa: 1500, knapsacksPerHa: tanks), closeTo(112.5, 0.01));
    });

    test('needs a label rate from the farmer', () {
      expect(() => productPerTank(labelRatePerHa: 0, knapsacksPerHa: 13), throwsArgumentError);
    });
  });

  group('maize yield forecast', () {
    test('grain at 12.5% moisture is not adjusted', () {
      // 10 kg from 20 m2 -> 5,000 kg/ha.
      expect(maizeYieldKgPerHa(grainKgFrom20m2: 10, moisturePercent: 12.5), closeTo(5000, 0.001));
    });

    test('wetter grain is corrected down', () {
      // 10 x (100 - 20) / 87.5 x 500 = 4,571.4 kg/ha
      expect(maizeYieldKgPerHa(grainKgFrom20m2: 10, moisturePercent: 20), closeTo(4571.43, 0.01));
    });

    test('averages several samples', () {
      expect(
        averageMaizeYieldKgPerHa(grainKgSamples: [8, 10, 12], moisturePercent: 12.5),
        closeTo(5000, 0.001),
      );
    });

    test('20 m2 row lengths match the guide', () {
      expect(rowLengthFor20m2(0.9), closeTo(22.2, 0.1));
      expect(rowLengthFor20m2(0.75), closeTo(26.7, 0.1));
    });

    test('rejects impossible moisture', () {
      expect(() => maizeYieldKgPerHa(grainKgFrom20m2: 10, moisturePercent: 100), throwsArgumentError);
    });
  });
}
