import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/json_store.dart';
import '../domain/weather_models.dart';

/// What the weather screens get: the forecast, the seasonal outlook and how fresh they are.
class WeatherData {
  const WeatherData({
    required this.forecast,
    required this.fetchedAt,
    this.seasonal,
    this.fromCache = false,
    this.refreshError,
  });

  final WeatherSnapshot forecast;
  final SeasonalOutlook? seasonal;
  final DateTime fetchedAt;

  /// True when this came from the phone, not the network.
  final bool fromCache;

  /// Set when a refresh failed and older cached data is shown instead.
  final Object? refreshError;

  bool get isStale => refreshError != null;
}

/// No network and nothing cached yet.
class WeatherUnavailable implements Exception {
  const WeatherUnavailable(this.cause);

  final Object cause;

  @override
  String toString() => 'WeatherUnavailable($cause)';
}

/// Swappable weather source: Open-Meteo today; Zimbabwe Meteorological
/// Services Department data or the Easy Farm backend later.
abstract class WeatherRepository {
  Future<WeatherData> load({required double latitude, required double longitude, bool forceRefresh = false});
}

/// Raw JSON from a provider in Open-Meteo format.
abstract class WeatherSource {
  Future<Map<String, dynamic>> forecast(double latitude, double longitude);
  Future<Map<String, dynamic>> seasonal(double latitude, double longitude);
}

/// Open-Meteo (https://open-meteo.com): free for non-commercial use, no API
/// key, CC BY 4.0 — the attribution is shown on the weather screen.
class OpenMeteoSource implements WeatherSource {
  OpenMeteoSource({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  static Dio _defaultDio() {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      responseType: ResponseType.json,
    ));
    dio.interceptors.add(RetryInterceptor(dio));
    return dio;
  }

  static const forecastUrl = 'https://api.open-meteo.com/v1/forecast';
  static const seasonalUrl = 'https://seasonal-api.open-meteo.com/v1/seasonal';

  static Map<String, dynamic> forecastQuery(double lat, double lon) => {
        'latitude': lat,
        'longitude': lon,
        'daily': 'precipitation_sum,precipitation_probability_max,temperature_2m_max,temperature_2m_min,'
            'et0_fao_evapotranspiration,wind_speed_10m_max',
        'hourly': 'precipitation,wind_speed_10m',
        'past_days': 14,
        'forecast_days': 16,
        'timezone': 'Africa/Harare',
      };

  /// Parameter names checked against the live API (monthly mean and anomaly, in mm).
  static Map<String, dynamic> seasonalQuery(double lat, double lon) => {
        'latitude': lat,
        'longitude': lon,
        'monthly': 'precipitation_mean,precipitation_anomaly',
        'timezone': 'Africa/Harare',
      };

  @override
  Future<Map<String, dynamic>> forecast(double latitude, double longitude) async =>
      (await _dio.get<Map<String, dynamic>>(forecastUrl, queryParameters: forecastQuery(latitude, longitude))).data!;

  @override
  Future<Map<String, dynamic>> seasonal(double latitude, double longitude) async =>
      (await _dio.get<Map<String, dynamic>>(seasonalUrl, queryParameters: seasonalQuery(latitude, longitude))).data!;
}

/// Weather through the Easy Farm backend's cache (GET /v1/weather), which
/// shares one Open-Meteo call per ~10 km square and 3 hours. Same JSON shape.
class BackendWeatherSource implements WeatherSource {
  BackendWeatherSource(this.api);

  final ApiClient api;

  Future<Map<String, dynamic>> _get(double lat, double lon, String kind) async =>
      (await api.get<Map<String, dynamic>>('/v1/weather', query: {'lat': lat, 'lon': lon, 'kind': kind})).data!;

  @override
  Future<Map<String, dynamic>> forecast(double latitude, double longitude) => _get(latitude, longitude, 'forecast');

  @override
  Future<Map<String, dynamic>> seasonal(double latitude, double longitude) => _get(latitude, longitude, 'seasonal');
}

/// Caches the last response per location. Uses the cache for up to
/// [maxAge] (3 h) unless forced; on failure falls back to the cache.
class CachedWeatherRepository implements WeatherRepository {
  CachedWeatherRepository({
    required this.source,
    required this.store,
    DateTime Function()? clock,
    this.maxAge = const Duration(hours: 3),
  }) : clock = clock ?? DateTime.now;

  final WeatherSource source;
  final JsonStore store;
  final DateTime Function() clock;
  final Duration maxAge;

  static String cacheKey(double lat, double lon) => 'weather_v1:${lat.toStringAsFixed(2)},${lon.toStringAsFixed(2)}';

  @override
  Future<WeatherData> load({required double latitude, required double longitude, bool forceRefresh = false}) async {
    final key = cacheKey(latitude, longitude);
    final cached = await _readCache(key);
    if (cached != null && !forceRefresh && clock().difference(cached.fetchedAt) < maxAge) {
      return cached;
    }
    try {
      final forecastJson = await source.forecast(latitude, longitude);
      Map<String, dynamic>? seasonalJson;
      try {
        seasonalJson = await source.seasonal(latitude, longitude);
      } catch (_) {
        // The outlook changes slowly: keep the previous one if this call fails.
        seasonalJson = cached?.rawSeasonal;
      }
      final now = clock();
      await store.write(key, {'fetched_at': now.toIso8601String(), 'forecast': forecastJson, 'seasonal': seasonalJson});
      return WeatherData(
        forecast: WeatherSnapshot.fromOpenMeteo(forecastJson),
        seasonal: seasonalJson == null ? null : SeasonalOutlook.fromOpenMeteo(seasonalJson),
        fetchedAt: now,
      );
    } catch (e) {
      if (cached != null) {
        return WeatherData(
          forecast: cached.forecast,
          seasonal: cached.seasonal,
          fetchedAt: cached.fetchedAt,
          fromCache: true,
          refreshError: e,
        );
      }
      throw WeatherUnavailable(e);
    }
  }

  Future<_Cached?> _readCache(String key) async {
    try {
      final raw = await store.read(key);
      if (raw is! Map) return null;
      final json = raw.cast<String, dynamic>();
      final forecastJson = (json['forecast'] as Map).cast<String, dynamic>();
      final seasonalJson = (json['seasonal'] as Map?)?.cast<String, dynamic>();
      return _Cached(
        forecast: WeatherSnapshot.fromOpenMeteo(forecastJson),
        seasonal: seasonalJson == null ? null : SeasonalOutlook.fromOpenMeteo(seasonalJson),
        fetchedAt: DateTime.parse(json['fetched_at'] as String),
        rawSeasonal: seasonalJson,
      );
    } catch (_) {
      return null; // A broken cache is treated as no cache.
    }
  }
}

class _Cached extends WeatherData {
  const _Cached({required super.forecast, required super.fetchedAt, super.seasonal, this.rawSeasonal})
      : super(fromCache: true);

  final Map<String, dynamic>? rawSeasonal;
}
