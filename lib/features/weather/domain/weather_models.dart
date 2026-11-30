/// Weather data used by the advice engine. Pure Dart.
library;

/// A calendar day without time (local).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _parseDay(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DateTime _parseHour(String s) {
  final p = s.split('T');
  final day = _parseDay(p[0]);
  final hm = p[1].split(':');
  return DateTime(day.year, day.month, day.day, int.parse(hm[0]), int.parse(hm[1]));
}

double? _num(List? list, int i) {
  if (list == null || i >= list.length) return null;
  final v = list[i];
  return v is num ? v.toDouble() : null;
}

class DailyWeather {
  const DailyWeather({
    required this.date,
    this.precipitationMm,
    this.precipitationProbability,
    this.tempMaxC,
    this.tempMinC,
    this.et0Mm,
    this.windMaxKmh,
  });

  final DateTime date;
  final double? precipitationMm;
  final double? precipitationProbability;
  final double? tempMaxC;
  final double? tempMinC;
  final double? et0Mm;
  final double? windMaxKmh;
}

class HourlyWeather {
  const HourlyWeather({required this.time, this.precipitationMm, this.windKmh});

  final DateTime time;
  final double? precipitationMm;
  final double? windKmh;
}

/// Short-range forecast, including past days (Open-Meteo `past_days`).
class WeatherSnapshot {
  const WeatherSnapshot({
    required this.latitude,
    required this.longitude,
    required this.daily,
    required this.hourly,
    this.elevationM,
  });

  /// Parses an Open-Meteo `/v1/forecast` response. Missing values become null.
  factory WeatherSnapshot.fromOpenMeteo(Map<String, dynamic> json) {
    final d = (json['daily'] as Map?)?.cast<String, dynamic>() ?? const {};
    final h = (json['hourly'] as Map?)?.cast<String, dynamic>() ?? const {};
    final days = (d['time'] as List?) ?? const [];
    final hours = (h['time'] as List?) ?? const [];
    return WeatherSnapshot(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      elevationM: (json['elevation'] as num?)?.toDouble(),
      daily: [
        for (var i = 0; i < days.length; i++)
          DailyWeather(
            date: _parseDay(days[i] as String),
            precipitationMm: _num(d['precipitation_sum'] as List?, i),
            precipitationProbability: _num(d['precipitation_probability_max'] as List?, i),
            tempMaxC: _num(d['temperature_2m_max'] as List?, i),
            tempMinC: _num(d['temperature_2m_min'] as List?, i),
            et0Mm: _num(d['et0_fao_evapotranspiration'] as List?, i),
            windMaxKmh: _num(d['wind_speed_10m_max'] as List?, i),
          ),
      ],
      hourly: [
        for (var i = 0; i < hours.length; i++)
          HourlyWeather(
            time: _parseHour(hours[i] as String),
            precipitationMm: _num(h['precipitation'] as List?, i),
            windKmh: _num(h['wind_speed_10m'] as List?, i),
          ),
      ],
    );
  }

  final double latitude;
  final double longitude;
  final double? elevationM;
  final List<DailyWeather> daily;
  final List<HourlyWeather> hourly;

  DailyWeather? day(DateTime date) {
    final d = dateOnly(date);
    for (final x in daily) {
      if (x.date == d) return x;
    }
    return null;
  }

  /// Days from [from] (inclusive), in date order.
  List<DailyWeather> daysFrom(DateTime from) => [for (final x in daily) if (!x.date.isBefore(dateOnly(from))) x];
}

class SeasonalMonth {
  const SeasonalMonth({required this.month, this.meanMm, this.anomalyMm});

  final DateTime month;
  final double? meanMm;

  /// Difference from the normal for this month, in mm (negative = drier).
  final double? anomalyMm;
}

/// Monthly outlook from Open-Meteo's seasonal API (ECMWF).
class SeasonalOutlook {
  const SeasonalOutlook(this.months);

  /// Parses `/v1/seasonal?monthly=precipitation_mean,precipitation_anomaly`.
  factory SeasonalOutlook.fromOpenMeteo(Map<String, dynamic> json) {
    final m = (json['monthly'] as Map?)?.cast<String, dynamic>() ?? const {};
    final times = (m['time'] as List?) ?? const [];
    return SeasonalOutlook([
      for (var i = 0; i < times.length; i++)
        SeasonalMonth(
          month: _parseDay(times[i] as String),
          meanMm: _num(m['precipitation_mean'] as List?, i),
          anomalyMm: _num(m['precipitation_anomaly'] as List?, i),
        ),
    ]);
  }

  final List<SeasonalMonth> months;

  /// Rain over the [count] months starting with the month of [from], as a
  /// percentage above (+) or below (−) normal. Null if data is missing.
  double? percentAnomaly(DateTime from, int count) {
    final start = DateTime(from.year, from.month);
    final picked = [for (final m in months) if (!m.month.isBefore(start)) m].take(count).toList();
    if (picked.length < count || picked.any((m) => m.meanMm == null || m.anomalyMm == null)) return null;
    final mean = picked.fold<double>(0, (s, m) => s + m.meanMm!);
    final anomaly = picked.fold<double>(0, (s, m) => s + m.anomalyMm!);
    final normal = mean - anomaly;
    if (normal <= 0) return null;
    return anomaly / normal * 100;
  }
}

class RainGaugeReading {
  const RainGaugeReading({required this.date, required this.mm});

  factory RainGaugeReading.fromJson(Map<String, dynamic> json) =>
      RainGaugeReading(date: _parseDay(json['date'] as String), mm: (json['mm'] as num).toDouble());

  final DateTime date;
  final double mm;

  Map<String, dynamic> toJson() => {
        'date': '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
        'mm': mm,
      };
}
