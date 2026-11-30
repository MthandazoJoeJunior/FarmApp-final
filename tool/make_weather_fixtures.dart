import 'dart:convert';
import 'dart:io';

String d(DateTime t) => '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// 30 days: 14 past + today + 15 ahead (Open-Meteo past_days=14, forecast_days=16).
Map<String, dynamic> build({
  required DateTime today,
  required List<double> rain,
  required List<double> tmax,
  required List<double> tmin,
  double elevation = 1484,
  double hourRain = 0,
  double hourWind = 8,
}) {
  final start = today.subtract(const Duration(days: 14));
  final days = [for (var i = 0; i < 30; i++) start.add(Duration(days: i))];
  final hours = <String>[], hp = <double>[], hw = <double>[];
  for (var i = 0; i < 30; i++) {
    for (var h = 0; h < 24; h++) {
      hours.add('${d(days[i])}T${h.toString().padLeft(2, '0')}:00');
      // Today's daytime hours carry the hourly rain/wind used by the spray rule.
      final isToday = i == 14 && h >= 10 && h < 16;
      hp.add(isToday ? hourRain : 0);
      hw.add(isToday ? hourWind : 10);
    }
  }
  return {
    'latitude': -17.82, 'longitude': 31.05, 'elevation': elevation, 'timezone': 'Africa/Harare',
    'daily_units': {'precipitation_sum': 'mm'},
    'daily': {
      'time': [for (final t in days) d(t)],
      'precipitation_sum': rain,
      'precipitation_probability_max': [for (final r in rain) r > 1 ? 80 : 10],
      'temperature_2m_max': tmax,
      'temperature_2m_min': tmin,
      'et0_fao_evapotranspiration': List.filled(30, 5.0),
      'wind_speed_10m_max': List.filled(30, 14.0),
    },
    'hourly': {'time': hours, 'precipitation': hp, 'wind_speed_10m': hw},
  };
}

void write(String name, Map<String, dynamic> j) =>
    File('test/fixtures/weather/$name.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(j));

void main() {
  final nov20 = DateTime(2026, 11, 20);
  final warmMax = List<double>.filled(30, 29), warmMin = List<double>.filled(30, 16);

  // Wet week: 32 mm in the last 7 days (40 mm in 15), 40 mm forecast over the next 10 days.
  write('wet_week', build(today: nov20, tmax: warmMax, tmin: warmMin, rain: [
    0, 0, 3, 0, 0, 0, 0, 5, 0, 8, 0, 12, 6, 4, 2, //
    6, 4, 0, 8, 3, 0, 5, 7, 2, 5, 3, 0, 4, 6, 2,
  ]));

  // Dry spell: 30 mm last week, then 15 dry forecast days (0.5 mm each).
  write('dry_spell', build(today: nov20, tmax: warmMax, tmin: warmMin, rain: [
    0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 10, 0, 6, 4, 0, //
    ...List.filled(15, 0.5),
  ]));

  // Heavy rain: 65 mm forecast in 3 days, 25 mm tomorrow, rain and wind in the next hours.
  write('heavy_rain', build(today: nov20, tmax: warmMax, tmin: warmMin, hourRain: 0.5, hourWind: 20, rain: [
    0, 0, 0, 0, 0, 0, 0, 0, 5, 5, 5, 5, 5, 5, 5, //
    25, 10, 65, 10, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5,
  ]));

  // Frost: winter, dry, 1 °C forecast on 12 July.
  final jul10 = DateTime(2026, 7, 10);
  write('frost', build(
    today: jul10,
    rain: List.filled(30, 0),
    tmax: List.filled(30, 22),
    tmin: [for (var i = 0; i < 30; i++) i == 16 ? 1.0 : 6.0],
  ));
}
