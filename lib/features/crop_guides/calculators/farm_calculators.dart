/// Farm calculators from the Seed Co guides. Pure Dart, no Flutter imports.
///
/// Sources (docs/sources, PDF page):
/// - Plant population: Seedco.pdf p.10
/// - Fertiliser conversions (1 ha = 2.5 acres, 1 bag = 50 kg): Seedco.pdf p.6
/// - Knapsack mix: Sugar beans.pdf p.30
/// - Maize yield forecast: Seedco.pdf pp.18–19
library;

/// Hectares to acres, as used in the Seed Co guides.
const double acresPerHectare = 2.5;

/// Kilograms in one bag of fertiliser.
const double kgPerBag = 50;

/// Grain moisture that maize yields are corrected to.
const double standardMaizeMoisture = 12.5;

/// Area reaped for a maize yield sample, in square metres.
const double yieldSampleAreaM2 = 20;

void _requirePositive(num value, String name) {
  if (value.isNaN || value <= 0) {
    throw ArgumentError.value(value, name, 'must be greater than zero');
  }
}

/// Plants per hectare = 10,000 / row spacing (m) / station spacing (m) x plants per station.
double plantPopulationPerHa({
  required double rowSpacingM,
  required double stationSpacingM,
  required int plantsPerStation,
}) {
  _requirePositive(rowSpacingM, 'rowSpacingM');
  _requirePositive(stationSpacingM, 'stationSpacingM');
  _requirePositive(plantsPerStation, 'plantsPerStation');
  return 10000 / rowSpacingM / stationSpacingM * plantsPerStation;
}

/// kg/ha to 50 kg bags per hectare.
double kgPerHaToBagsPerHa(double kgPerHa) => kgPerHa / kgPerBag;

/// 50 kg bags per hectare to kg/ha.
double bagsPerHaToKgPerHa(double bagsPerHa) => bagsPerHa * kgPerBag;

/// kg/ha to kg per acre.
double kgPerHaToKgPerAcre(double kgPerHa) => kgPerHa / acresPerHectare;

/// kg per acre to kg/ha.
double kgPerAcreToKgPerHa(double kgPerAcre) => kgPerAcre * acresPerHectare;

/// Knapsacks needed per hectare = spray volume (L/ha) / tank size (L).
double knapsacksPerHa({required double sprayVolumeLPerHa, required double tankSizeL}) {
  _requirePositive(sprayVolumeLPerHa, 'sprayVolumeLPerHa');
  _requirePositive(tankSizeL, 'tankSizeL');
  return sprayVolumeLPerHa / tankSizeL;
}

/// Product per knapsack = label rate per hectare / knapsacks per hectare.
///
/// The farmer must enter [labelRatePerHa] from the product label.
/// Easy Farm never suggests a rate.
double productPerTank({required double labelRatePerHa, required double knapsacksPerHa}) {
  _requirePositive(labelRatePerHa, 'labelRatePerHa');
  _requirePositive(knapsacksPerHa, 'knapsacksPerHa');
  return labelRatePerHa / knapsacksPerHa;
}

/// Row length (m) that covers 20 m² at a given row spacing (m).
/// 0.9 m rows → 22.2 m (the guide rounds to 22 m); 0.75 m rows → 26.7 m.
double rowLengthFor20m2(double rowSpacingM) {
  _requirePositive(rowSpacingM, 'rowSpacingM');
  return yieldSampleAreaM2 / rowSpacingM;
}

/// Maize yield (kg/ha at 12.5% moisture) from the grain reaped on 20 m²:
/// grain kg x (100 – moisture%) / (100 – 12.5) x 10,000 / 20.
double maizeYieldKgPerHa({required double grainKgFrom20m2, required double moisturePercent}) {
  if (grainKgFrom20m2.isNaN || grainKgFrom20m2 < 0) {
    throw ArgumentError.value(grainKgFrom20m2, 'grainKgFrom20m2', 'must not be negative');
  }
  if (moisturePercent.isNaN || moisturePercent < 0 || moisturePercent >= 100) {
    throw ArgumentError.value(moisturePercent, 'moisturePercent', 'must be between 0 and 100');
  }
  return grainKgFrom20m2 *
      (100 - moisturePercent) /
      (100 - standardMaizeMoisture) *
      10000 /
      yieldSampleAreaM2;
}

/// Average yield (kg/ha) over several 20 m² samples (the guide suggests 3–4).
double averageMaizeYieldKgPerHa({
  required List<double> grainKgSamples,
  required double moisturePercent,
}) {
  if (grainKgSamples.isEmpty) {
    throw ArgumentError.value(grainKgSamples, 'grainKgSamples', 'needs at least one sample');
  }
  final total = grainKgSamples
      .map((g) => maizeYieldKgPerHa(grainKgFrom20m2: g, moisturePercent: moisturePercent))
      .reduce((a, b) => a + b);
  return total / grainKgSamples.length;
}
