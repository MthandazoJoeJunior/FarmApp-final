import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/app_settings.dart';
import '../../data/models/crop.dart';
import '../../data/providers.dart';
import '../seeds/domain/seed_variety.dart';
import '../seeds/seed_providers.dart';
import '../farm/farm_providers.dart';
import '../weather/weather_providers.dart';
import 'data/growth_repository.dart';
import 'data/growth_vision_service.dart';
import 'data/photo_service.dart';
import 'domain/growth_benchmarks.dart';
import 'domain/growth_context.dart';
import 'domain/growth_models.dart';
import 'domain/growth_rules.dart';

final growthBenchmarksProvider = FutureProvider<GrowthBenchmarks>((ref) async {
  final raw = await ref.watch(assetBundleProvider).loadString('assets/data/growth_benchmarks.json');
  return GrowthBenchmarks.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});

final growthRulesProvider = FutureProvider<GrowthRules>((ref) async {
  final raw = await ref.watch(assetBundleProvider).loadString('assets/data/growth_rules.json');
  return GrowthRules.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});

final growthRepositoryProvider = Provider<GrowthRepository>((ref) => GrowthRepository(ref.watch(jsonStoreProvider)));

final photoSourceProvider = Provider<PhotoSource>((ref) => ImagePickerPhotoSource());

final photoStoreProvider = Provider<PhotoStore>((ref) => FilePhotoStore());

final photoPreparerProvider = Provider<PhotoPreparer>((ref) => preparePhotoInBackground);

final growthVisionServiceProvider =
    Provider<GrowthVisionService>((ref) => ApiGrowthVisionService(ref.watch(apiClientProvider)));

final _random = math.Random();

/// Short unique id for plantings, scans and photo files.
String newGrowthId(String prefix, DateTime now) =>
    '${prefix}_${now.millisecondsSinceEpoch.toRadixString(36)}${_random.nextInt(1 << 20).toRadixString(36)}';

final growthProvider = AsyncNotifierProvider<GrowthController, GrowthState>(GrowthController.new);

class GrowthController extends AsyncNotifier<GrowthState> {
  GrowthRepository get _repo => ref.read(growthRepositoryProvider);

  @override
  Future<GrowthState> build() => _repo.load();

  Future<void> _set(GrowthState next) async {
    state = AsyncData(next);
    await _repo.save(next);
  }

  GrowthState get _current => state.value ?? const GrowthState();

  /// Adds or replaces a planting.
  Future<void> savePlanting(Planting p) async {
    final s = _current;
    await _set(GrowthState(plantings: [for (final x in s.plantings) if (x.id != p.id) x, p], scans: s.scans));
  }

  /// Deletes a planting with its scans and their photos.
  Future<void> deletePlanting(String id) async {
    final s = _current;
    final photos = ref.read(photoStoreProvider);
    for (final scan in s.scansFor(id)) {
      for (final m in scan.plants) {
        if (m.photoPath != null) await photos.delete(m.photoPath!);
      }
    }
    await _set(GrowthState(
      plantings: [for (final x in s.plantings) if (x.id != id) x],
      scans: [for (final x in s.scans) if (x.plantingId != id) x],
    ));
  }

  Future<void> saveScan(GrowthScan scan) async {
    final s = _current;
    await _set(GrowthState(plantings: s.plantings, scans: [for (final x in s.scans) if (x.id != scan.id) x, scan]));
  }
}

/// What the app already knows about a planting before the survey.
class GrowthKnown {
  const GrowthKnown({this.rain, this.recentDryDays, this.drySpellAhead = false, this.dryRunLimit = 7, this.soilType});

  final RainSincePlanting? rain;

  /// Longest run of dry days in the recent past (weather model + gauge).
  final int? recentDryDays;
  final bool drySpellAhead;
  final int dryRunLimit;
  final String? soilType;

  /// Null when there is no weather to judge by.
  bool? get drySpell => recentDryDays == null ? null : (drySpellAhead || recentDryDays! >= dryRunLimit);
}

/// Rain and dry-spell facts from the weather feature for one planting.
/// Works without a farm or weather: the fields are then null.
final growthKnownProvider = Provider.family<GrowthKnown, String>((ref, plantingId) {
  final planting = ref.watch(growthProvider).value?.planting(plantingId);
  final weather = ref.watch(weatherProvider).value;
  final gauge = ref.watch(rainGaugeProvider).value ?? const [];
  final rules = ref.watch(weatherRulesProvider).value;
  final report = ref.watch(adviceProvider).value;
  final farm = ref.watch(activeFarmProvider).value;
  final now = ref.watch(clockProvider)();
  if (planting == null) return const GrowthKnown();
  final limit = rules?.int_('dry_spell', 'min_days') ?? 7;
  final below = rules?.num_('dry_spell', 'dry_day_below_mm') ?? 2;
  return GrowthKnown(
    rain: weather == null && gauge.isEmpty
        ? null
        : rainSincePlanting(planted: planting.plantingDate, today: now, weather: weather?.forecast, gauge: gauge),
    recentDryDays:
        weather == null ? null : recentDryRun(weather: weather.forecast, today: now, gauge: gauge, dryDayBelowMm: below),
    drySpellAhead: report?.advice.any((a) => a.id == 'dry_spell') ?? false,
    dryRunLimit: limit,
    soilType: farm?.soil.name,
  );
});

/// Everything the Growth check screens read, ready together.
class GrowthDeps {
  const GrowthDeps({required this.growth, required this.crops, required this.benchmarks, required this.rules, this.seeds});

  final GrowthState growth;
  final CropCatalog crops;
  final GrowthBenchmarks benchmarks;
  final GrowthRules rules;

  /// Optional: only used for variety names.
  final SeedCatalog? seeds;

  String cropName(String id) => crops.byId(id)?.name ?? id;

  String? varietyName(Planting p) =>
      (p.varietyId == null ? null : seeds?.byId(p.varietyId!)?.name) ?? p.varietyOther;
}

final growthDepsProvider = Provider<AsyncValue<GrowthDeps>>((ref) {
  final growth = ref.watch(growthProvider);
  final crops = ref.watch(cropCatalogProvider);
  final benchmarks = ref.watch(growthBenchmarksProvider);
  final rules = ref.watch(growthRulesProvider);
  final seeds = ref.watch(seedCatalogProvider);
  for (final v in <AsyncValue<Object?>>[growth, crops, benchmarks, rules]) {
    if (v case AsyncError(:final error, :final stackTrace)) return AsyncError(error, stackTrace);
  }
  if (!growth.hasValue || !crops.hasValue || !benchmarks.hasValue || !rules.hasValue || seeds.isLoading) {
    return const AsyncLoading();
  }
  return AsyncData(GrowthDeps(
    growth: growth.requireValue,
    crops: crops.requireValue,
    benchmarks: benchmarks.requireValue,
    rules: rules.requireValue,
    seeds: seeds.value,
  ));
});

/// The facts the rules test for [scan] with [answers].
Map<String, Object?> factsForScan({
  required GrowthDeps deps,
  required GrowthScan scan,
  required SurveyAnswers answers,
  required GrowthKnown known,
  String? regionId,
}) {
  final planting = deps.growth.planting(scan.plantingId);
  final crop = planting == null ? null : deps.crops.byId(planting.cropId);
  return growthFacts(
    cropId: planting?.cropId ?? '',
    answers: answers,
    status: scan.status,
    daysAfterEmergence: scan.day,
    drySpell: known.drySpell,
    soilType: known.soilType,
    irrigated: planting?.irrigated,
    targetPopulationMin:
        crop == null ? null : targetPopulationMin(crop, regionId: regionId, irrigated: planting!.irrigated),
    inPlantingWindow: crop == null ? null : inPlantingWindow(crop, scan.date),
  );
}

/// Likely causes for a scan, from its saved answers (re-evaluated, so rule
/// changes in growth_rules.json apply to old scans too).
final scanDiagnosisProvider = Provider.family<AsyncValue<List<Diagnosis>>, String>((ref, scanId) {
  final deps = ref.watch(growthDepsProvider);
  final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
  return deps.whenData((d) {
    final scan = d.growth.scan(scanId);
    if (scan == null) return const <Diagnosis>[];
    final known = ref.watch(growthKnownProvider(scan.plantingId));
    return d.rules.diagnose(factsForScan(deps: d, scan: scan, answers: scan.answers, known: known, regionId: regionId));
  });
});
