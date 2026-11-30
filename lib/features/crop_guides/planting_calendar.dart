import '../../data/models/crop.dart';

enum PlantingTiming { now, soon, notNow, unknown }

/// Whether [crop] is normally planted in [month] (1–12), from the sourced
/// `planting_months` facts. "Soon" means next month.
PlantingTiming plantingTiming(Crop crop, int month) {
  final months = crop.agronomy.plantingMonthSet;
  if (months.isEmpty) return PlantingTiming.unknown;
  if (months.contains(month)) return PlantingTiming.now;
  if (months.contains(month % 12 + 1)) return PlantingTiming.soon;
  return PlantingTiming.notNow;
}

/// The month after [month] in which any of [crops] is planted, or null.
List<Crop> nextToPlant(List<Crop> crops, int month) {
  for (var i = 1; i <= 12; i++) {
    final m = (month - 1 + i) % 12 + 1;
    final hits = [for (final c in crops) if (c.agronomy.plantingMonthSet.contains(m)) c];
    if (hits.isNotEmpty) return hits;
  }
  return const [];
}
