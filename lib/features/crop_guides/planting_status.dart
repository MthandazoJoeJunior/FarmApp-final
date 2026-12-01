import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../farm/farm_providers.dart';
import '../weather/domain/advice.dart';
import '../weather/weather_providers.dart';
import 'planting_calendar.dart';

/// What every screen shows about planting a crop now. One source, so the
/// crop grid, Home and the crop guide always agree.
enum PlantingView {
  /// Weather says the soil is likely ready.
  plantNow,

  /// Weather says not yet (not enough rain, or dry days ahead).
  wait,

  /// The planting window has just passed.
  late,

  /// No weather for the farm, but this is a planting month (calendar only).
  plantingTime,

  /// No weather for the farm; planting starts next month (calendar only).
  soon,

  /// Not planting time.
  notNow,

  /// No planting information for this crop.
  unknown,
}

class CropPlantingView {
  const CropPlantingView(this.kind, {this.advice, this.fromWeather = false});

  final PlantingView kind;

  /// The weather advice behind the status, when there is one.
  final Advice? advice;

  /// True when the status comes from the farm's weather, not the calendar.
  final bool fromWeather;

  /// Crops worth planting now (shown on Home).
  bool get isGo => kind == PlantingView.plantNow || kind == PlantingView.plantingTime;
}

final cropPlantingViewProvider = Provider.family<CropPlantingView, String>((ref, cropId) {
  final report = ref.watch(adviceProvider).value;
  if (report != null) {
    final status = report.plantingFor(cropId);
    final kind = switch (status.signal) {
      PlantingSignal.plantNow => PlantingView.plantNow,
      PlantingSignal.wait => PlantingView.wait,
      PlantingSignal.late => PlantingView.late,
      PlantingSignal.outOfWindow => PlantingView.notNow,
      PlantingSignal.unknown => PlantingView.unknown,
    };
    return CropPlantingView(kind, advice: status.advice, fromWeather: true);
  }
  // No weather for the farm (no location yet, or still loading): use the planting calendar.
  final crop = ref.watch(cropCatalogProvider).value?.byId(cropId);
  if (crop == null) return const CropPlantingView(PlantingView.unknown);
  final month = ref.watch(clockProvider)().month;
  return CropPlantingView(switch (plantingTiming(crop, month)) {
    PlantingTiming.now => PlantingView.plantingTime,
    PlantingTiming.soon => PlantingView.soon,
    PlantingTiming.notNow => PlantingView.notNow,
    PlantingTiming.unknown => PlantingView.unknown,
  });
});
