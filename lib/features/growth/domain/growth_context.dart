/// What the app already knows before the survey: rain, dry spells, target
/// plant population. Pure Dart.
library;

import '../../../data/models/crop.dart';
import '../../weather/domain/weather_models.dart';
import 'growth_models.dart';

/// Rain since planting, from the farmer's gauge and the weather model's past days.
class RainSincePlanting {
  const RainSincePlanting({required this.gaugeMm, required this.gaugeDays, required this.modelMm, required this.modelDays});

  /// Sum of rain gauge readings since planting.
  final double gaugeMm;
  final int gaugeDays;

  /// Sum of the weather model's past days since planting (it only keeps about 2 weeks).
  final double modelMm;
  final int modelDays;
}

RainSincePlanting rainSincePlanting({
  required DateTime planted,
  required DateTime today,
  WeatherSnapshot? weather,
  List<RainGaugeReading> gauge = const [],
}) {
  final from = dateOnly(planted);
  final to = dateOnly(today);
  var g = 0.0;
  var gd = 0;
  for (final r in gauge) {
    final d = dateOnly(r.date);
    if (!d.isBefore(from) && !d.isAfter(to)) {
      g += r.mm;
      gd++;
    }
  }
  var m = 0.0;
  var md = 0;
  for (final d in weather?.daily ?? const <DailyWeather>[]) {
    if (!d.date.isBefore(from) && !d.date.isAfter(to) && d.precipitationMm != null) {
      m += d.precipitationMm!;
      md++;
    }
  }
  return RainSincePlanting(gaugeMm: g, gaugeDays: gd, modelMm: m, modelDays: md);
}

/// Longest run of past days (up to today) each with less than [dryDayBelowMm] of rain.
/// The farmer's gauge wins over the model on days it was read.
int recentDryRun({
  required WeatherSnapshot weather,
  required DateTime today,
  List<RainGaugeReading> gauge = const [],
  double dryDayBelowMm = 2,
}) {
  final g = {for (final r in gauge) dateOnly(r.date): r.mm};
  final t = dateOnly(today);
  var run = 0;
  var best = 0;
  for (final d in weather.daily) {
    if (d.date.isAfter(t)) break;
    final mm = g[d.date] ?? d.precipitationMm ?? 0;
    if (mm < dryDayBelowMm) {
      run++;
      if (run > best) best = run;
    } else {
      run = 0;
    }
  }
  return best;
}

/// The lowest plant population the crop guide aims for in this situation.
///
/// Uses a fact whose condition mentions dryland Regions IV–V when the farm is
/// dryland in Region IV or V; otherwise the general fact.
double? targetPopulationMin(Crop crop, {String? regionId, bool irrigated = false}) {
  final facts = crop.agronomy.targetPopulationPerHa.where((f) => f.min != null).toList();
  if (facts.isEmpty) return null;
  final dryAreas = !irrigated && (regionId == 'IV' || regionId == 'V');
  for (final f in facts) {
    final c = f.condition?.toLowerCase() ?? '';
    if (dryAreas && c.contains('dryland')) return f.min!.toDouble();
  }
  for (final f in facts) {
    if (f.condition == null) return f.min!.toDouble();
  }
  return facts.first.min!.toDouble();
}

/// Whether [date] falls in the crop's usual planting months; null when the guide has no months.
bool? inPlantingWindow(Crop crop, DateTime date) {
  final months = crop.agronomy.plantingMonthSet;
  return months.isEmpty ? null : months.contains(date.month);
}

/// Number of days a planting has been in the ground on [date].
int daysSincePlanting(Planting p, DateTime date) => daysBetween(p.plantingDate, date);
