import 'dart:convert';

import 'package:http/http.dart' as http;

/// Cache/proxy for Open-Meteo, keyed to a ~10 km grid with a 3 h TTL, so many
/// farms in one area cost one upstream call. Open-Meteo data: CC BY 4.0;
/// commercial use needs their paid plan (docs/RELEASE_CHECKLIST.md).
class WeatherProxy {
  WeatherProxy({
    this.base = 'https://api.open-meteo.com',
    this.seasonalBase = 'https://seasonal-api.open-meteo.com',
    this.ttl = const Duration(hours: 3),
    http.Client? client,
    DateTime Function()? clock,
  })  : _http = client ?? http.Client(),
        _clock = clock ?? DateTime.now;

  final String base;
  final String seasonalBase;
  final Duration ttl;
  final http.Client _http;
  final DateTime Function() _clock;
  final _cache = <String, (DateTime, String)>{};
  int upstreamCalls = 0;

  /// 0.1 degree is about 11 km at Zimbabwe's latitude.
  static double grid(double v) => (v * 10).round() / 10;

  /// Same parameters as the app's OpenMeteoSource.
  static Map<String, String> forecastQuery(double lat, double lon) => {
        'latitude': '$lat',
        'longitude': '$lon',
        'daily': 'precipitation_sum,precipitation_probability_max,temperature_2m_max,temperature_2m_min,'
            'et0_fao_evapotranspiration,wind_speed_10m_max',
        'hourly': 'precipitation,wind_speed_10m',
        'past_days': '14',
        'forecast_days': '16',
        'timezone': 'Africa/Harare',
      };

  static Map<String, String> seasonalQuery(double lat, double lon) => {
        'latitude': '$lat',
        'longitude': '$lon',
        'monthly': 'precipitation_mean,precipitation_anomaly',
        'timezone': 'Africa/Harare',
      };

  /// [kind] is `forecast` or `seasonal`. Returns the Open-Meteo JSON text.
  Future<String> get(double lat, double lon, {String kind = 'forecast'}) async {
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) throw const FormatException('lat/lon out of range');
    final glat = grid(lat);
    final glon = grid(lon);
    final key = '$kind:$glat,$glon';
    final hit = _cache[key];
    if (hit != null && _clock().difference(hit.$1) < ttl) return hit.$2;
    final uri = kind == 'seasonal'
        ? Uri.parse('$seasonalBase/v1/seasonal').replace(queryParameters: seasonalQuery(glat, glon))
        : Uri.parse('$base/v1/forecast').replace(queryParameters: forecastQuery(glat, glon));
    upstreamCalls++;
    final res = await _http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      if (hit != null) return hit.$2; // stale is better than nothing
      throw StateError('Open-Meteo answered ${res.statusCode}');
    }
    jsonDecode(res.body); // must be JSON
    _cache[key] = (_clock(), res.body);
    if (_cache.length > 5000) _cache.remove(_cache.keys.first);
    return res.body;
  }
}
