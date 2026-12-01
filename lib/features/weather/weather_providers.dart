import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/notification_service.dart';
import '../../core/settings/app_settings.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import '../farm/data/farm_repository.dart';
import '../farm/domain/farm.dart';
import '../farm/farm_providers.dart';
import 'data/crop_planting.dart';
import 'data/weather_repository.dart';
import 'domain/advice.dart';
import 'domain/alert_policy.dart';
import 'domain/weather_advisor.dart';
import 'domain/weather_models.dart';
import 'domain/weather_rules.dart';
import '../../core/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;

final weatherRulesProvider = FutureProvider<WeatherRules>((ref) async {
  final raw = await ref.watch(assetBundleProvider).loadString('assets/data/weather_rules.json');
  return WeatherRules(jsonDecode(raw) as Map<String, dynamic>);
});

/// Open-Meteo directly by default; the backend cache when WEATHER_VIA_BACKEND is set.
final weatherSourceProvider = Provider<WeatherSource>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.live && config.weatherViaBackend ? BackendWeatherSource(ref.watch(apiClientProvider)) : OpenMeteoSource();
});

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) => CachedWeatherRepository(
      source: ref.watch(weatherSourceProvider),
      store: ref.watch(jsonStoreProvider),
      clock: ref.watch(clockProvider),
    ));

final notificationServiceProvider = Provider<NotificationService>((ref) => LocalNotificationService());

/// Weather for the active farm. Null when no farm location is set.
/// Loads lazily (never blocks app start) and reads the cache first.
final weatherProvider = AsyncNotifierProvider<WeatherController, WeatherData?>(
  WeatherController.new,
  // The repository already retries and falls back to the cache; show errors at once.
  retry: (_, _) => null,
);

class WeatherController extends AsyncNotifier<WeatherData?> {
  @override
  Future<WeatherData?> build() async {
    // Rebuild only when the farm's position changes, not on every farm edit.
    final loc = await ref.watch(
      farmsProvider.selectAsync((s) => s.active == null ? null : (s.active!.id, s.active!.latitude, s.active!.longitude)),
    );
    if (loc == null) return null;
    return _load(loc, force: false);
  }

  Future<WeatherData> _load((String, double, double) loc, {required bool force}) async {
    final (farmId, lat, lon) = loc;
    final data = await ref.read(weatherRepositoryProvider).load(latitude: lat, longitude: lon, forceRefresh: force);
    final elevation = data.forecast.elevationM;
    if (elevation != null) {
      // Save the altitude with the farm for lowveld/middleveld/highveld rules.
      Future.microtask(() => ref.read(farmsProvider.notifier).setElevation(farmId, elevation));
    }
    return data;
  }

  /// Pull to refresh: always asks the network; keeps showing old data on failure.
  Future<void> refresh() async {
    final farm = ref.read(activeFarmProvider).value;
    if (farm == null) return;
    final previous = state.value;
    state = await AsyncValue.guard(() => _load((farm.id, farm.latitude, farm.longitude), force: true));
    if (state.hasError && previous != null) {
      state = AsyncData(WeatherData(
        forecast: previous.forecast,
        seasonal: previous.seasonal,
        fetchedAt: previous.fetchedAt,
        fromCache: true,
        refreshError: state.error,
      ));
    }
  }
}

final rainGaugeRepositoryProvider = Provider<RainGaugeRepository>((ref) => RainGaugeRepository(ref.watch(jsonStoreProvider)));

/// Rain gauge readings for the active farm, newest first.
final rainGaugeProvider = AsyncNotifierProvider<RainGaugeController, List<RainGaugeReading>>(RainGaugeController.new);

class RainGaugeController extends AsyncNotifier<List<RainGaugeReading>> {
  String? _farmId;

  @override
  Future<List<RainGaugeReading>> build() async {
    _farmId = await ref.watch(farmsProvider.selectAsync((s) => s.active?.id));
    if (_farmId == null) return const [];
    return ref.read(rainGaugeRepositoryProvider).load(_farmId!);
  }

  Future<void> put(RainGaugeReading reading) async {
    if (_farmId == null) return;
    state = AsyncData(await ref.read(rainGaugeRepositoryProvider).put(_farmId!, reading));
  }

  Future<void> remove(DateTime date) async {
    if (_farmId == null) return;
    state = AsyncData(await ref.read(rainGaugeRepositoryProvider).remove(_farmId!, date));
  }
}

/// Everything the advisor needs, or null when there is no farm yet.
final adviceProvider = Provider<AsyncValue<AdviceReport?>>((ref) {
  final weather = ref.watch(weatherProvider);
  final rules = ref.watch(weatherRulesProvider);
  final crops = ref.watch(cropCatalogProvider);
  final regions = ref.watch(regionCatalogProvider);
  final gauge = ref.watch(rainGaugeProvider);
  final farm = ref.watch(activeFarmProvider);
  final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
  final clock = ref.watch(clockProvider);

  for (final v in <AsyncValue<Object?>>[weather, rules, crops, regions, farm]) {
    if (v case AsyncError(:final error, :final stackTrace)) return AsyncError(error, stackTrace);
  }
  if (!weather.hasValue || !rules.hasValue || !crops.hasValue || !regions.hasValue || !farm.hasValue) {
    return const AsyncLoading();
  }
  final data = weather.requireValue;
  if (data == null) return const AsyncData(null);
  return AsyncData(buildAdvice(
    rules: rules.requireValue,
    crops: crops.requireValue,
    regions: regions.requireValue,
    regionId: regionId,
    farm: farm.requireValue,
    weather: data,
    gauge: gauge.value ?? const [],
    now: clock(),
  ));
});

AdviceReport buildAdvice({
  required WeatherRules rules,
  required CropCatalog crops,
  required RegionCatalog regions,
  required String? regionId,
  required Farm? farm,
  required WeatherData weather,
  required List<RainGaugeReading> gauge,
  required DateTime now,
}) {
  final region = regionId == null ? null : regions.byId(regionId);
  return WeatherAdvisor(rules).evaluate(AdvisorInput(
    now: now,
    weather: weather.forecast,
    seasonal: weather.seasonal,
    gauge: gauge,
    farm: farm,
    regionCropIds: {for (final r in region?.recommendations ?? const <RegionRecommendation>[]) r.cropId},
    crops: cropPlantingsFrom(crops),
  ));
}

/// Sends at most one weather notification a day when alerts are on.
/// Runs while the app is open (there is no background job yet).
final weatherAlertsProvider = Provider<void>((ref) {
  final enabled = ref.watch(appSettingsProvider.select((s) => s.weatherAlerts));
  if (!enabled) return;
  ref.listen<AsyncValue<AdviceReport?>>(adviceProvider, (previous, next) async {
    final report = next.value;
    final farm = ref.read(activeFarmProvider).value;
    if (report == null || farm == null) return;
    final store = ref.read(jsonStoreProvider);
    const key = 'weather_alert_state_v1';
    final raw = await store.read(key);
    final decision = decideAlert(
      report: report,
      followedCrops: farm.crops.keys.toSet(),
      previous: raw is Map ? AlertState.fromJson(raw.cast<String, dynamic>()) : const AlertState(),
      now: ref.read(clockProvider)(),
    );
    await store.write(key, decision.state.toJson());
    final advice = decision.advice;
    if (advice != null) {
      await ref.read(notificationServiceProvider).show(
        title: lookupAppLocalizations(const Locale('en')).notificationTitle,
        body: '${advice.title}. ${advice.explanation}');
    }
  }, fireImmediately: true);
});
