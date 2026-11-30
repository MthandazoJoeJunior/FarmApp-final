import '../../../data/models/crop.dart';
import '../domain/weather_advisor.dart';

/// Planting months per altitude band, from crops.json `planting_months`.
CropPlanting cropPlantingFrom(Crop crop) {
  final byBand = <String, Set<int>>{};
  for (final f in crop.agronomy.plantingMonths) {
    byBand.putIfAbsent(f.band ?? 'all', () => <int>{}).addAll(f.months);
  }
  return CropPlanting(id: crop.id, name: crop.name, monthsByBand: byBand);
}

List<CropPlanting> cropPlantingsFrom(CropCatalog catalog) => [for (final c in catalog.crops) cropPlantingFrom(c)];
