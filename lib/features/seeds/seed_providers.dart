import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/app_settings.dart';
import '../../data/providers.dart';
import '../farm/domain/farm.dart';
import '../farm/farm_providers.dart';
import '../weather/domain/weather_models.dart';
import '../weather/weather_providers.dart';
import 'domain/seed_recommender.dart';
import 'domain/seed_variety.dart';

/// Seed catalogue bundled with the app. A newer version can later come from
/// the Easy Farm backend (Prompt 8) without an app release.
final seedCatalogProvider = FutureProvider<SeedCatalog>((ref) async {
  final raw = await ref.watch(assetBundleProvider).loadString('assets/data/seed_varieties.json');
  return SeedCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});

/// The farm's situation for [cropId]: region, water, planting date, outlook,
/// altitude band. Weather is optional — without it the outlook is unknown.
final seedQueryProvider = Provider.family<AsyncValue<SeedQuery>, String>((ref, cropId) {
  final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
  final regions = ref.watch(regionCatalogProvider);
  final farm = ref.watch(activeFarmProvider);
  final weather = ref.watch(weatherProvider).value;
  final rules = ref.watch(weatherRulesProvider).value;
  final now = ref.watch(clockProvider)();
  if (regions is AsyncError) return AsyncError(regions.error!, regions.stackTrace!);
  if (!regions.hasValue || farm.isLoading) return const AsyncLoading();

  final f = farm.value;
  final region = regionId == null ? null : regions.requireValue.byId(regionId);
  return AsyncData(SeedQuery(
    cropId: cropId,
    regionId: regionId,
    irrigated: f?.irrigated ?? false,
    plantingDate: f?.crops[cropId] ?? dateOnly(now),
    seasonEnd: region?.seasonEnd,
    outlookPercent: weather?.seasonal?.percentAnomaly(now, rules?.int_('seasonal', 'months') ?? 3),
    band: bandForElevation(
      f?.elevationM ?? weather?.forecast.elevationM,
      lowveldBelow: rules?.lowveldBelowM ?? 900,
      highveldAbove: rules?.highveldAboveM ?? 1250,
    ),
  ));
});

final seedRecommendationProvider = Provider.family<AsyncValue<SeedRecommendation>, String>((ref, cropId) {
  final catalog = ref.watch(seedCatalogProvider);
  final query = ref.watch(seedQueryProvider(cropId));
  if (catalog case AsyncError(:final error, :final stackTrace)) return AsyncError(error, stackTrace);
  if (query case AsyncError(:final error, :final stackTrace)) return AsyncError(error, stackTrace);
  if (!catalog.hasValue || !query.hasValue) return const AsyncLoading();
  return AsyncData(SeedRecommender(catalog.requireValue).recommend(query.requireValue));
});
