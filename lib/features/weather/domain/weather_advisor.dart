/// Region-aware weather advice. Pure Dart: every threshold and sentence comes
/// from `assets/data/weather_rules.json` ([WeatherRules]).
library;

import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../farm/domain/farm.dart';
import 'advice.dart';
import 'weather_models.dart';
import 'weather_rules.dart';

/// Planting months for one crop, by altitude band (`all`, `lowveld`, …),
/// taken from crops.json `planting_months`.
class CropPlanting {
  const CropPlanting({required this.id, required this.name, this.monthsByBand = const {}});

  final String id;
  final String name;
  final Map<String, Set<int>> monthsByBand;

  /// Months for [band]; facts marked `all` always count. If nothing matches
  /// the band (or the band is unknown), every band's months are used.
  Set<int> monthsFor(AltitudeBand? band) {
    final all = monthsByBand['all'] ?? const <int>{};
    final banded = band == null ? null : monthsByBand[band.name];
    if (banded != null) return {...all, ...banded};
    if (all.isNotEmpty && band != null) return all;
    return {for (final m in monthsByBand.values) ...m};
  }
}

class AdvisorInput {
  const AdvisorInput({
    required this.now,
    required this.weather,
    required this.crops,
    this.gauge = const [],
    this.seasonal,
    this.farm,
    this.regionCropIds = const {},
  });

  final DateTime now;
  final WeatherSnapshot weather;
  final List<RainGaugeReading> gauge;
  final SeasonalOutlook? seasonal;
  final Farm? farm;

  /// Crops recommended for the farm's natural region (regions.json).
  final Set<String> regionCropIds;
  final List<CropPlanting> crops;
}

class WeatherAdvisor {
  WeatherAdvisor(this.rules);

  final WeatherRules rules;

  AdviceReport evaluate(AdvisorInput input) => _Run(rules, input).run();
}

class _Run {
  _Run(this.r, this.i)
      : today = dateOnly(i.now),
        gauge = {for (final g in i.gauge) dateOnly(g.date): g.mm},
        band = bandForElevation(
          i.farm?.elevationM ?? i.weather.elevationM,
          lowveldBelow: r.lowveldBelowM,
          highveldAbove: r.highveldAboveM,
        );

  final WeatherRules r;
  final AdvisorInput i;
  final DateTime today;
  final Map<DateTime, double> gauge;
  final AltitudeBand? band;
  final advice = <Advice>[];
  final planting = <String, PlantingStatus>{};
  bool drySpellAhead = false;

  static final _date = DateFormat('EEE d MMM');

  Map<String, DateTime?> get followed => i.farm?.crops ?? const {};
  bool get inSeason => r.seasonMonths.contains(today.month);

  AdviceReport run() {
    for (final c in i.crops) {
      _planting(c);
    }
    _dryOrHeavy();
    _topDressing();
    _spray();
    _temperature();
    _seasonal();
    _wheatIrrigation();

    // Most urgent first; stable within the same severity (rule order above).
    final indexed = advice.asMap().entries.toList()
      ..sort((a, b) {
        final s = b.value.severity.rank.compareTo(a.value.severity.rank);
        return s != 0 ? s : a.key.compareTo(b.key);
      });
    return AdviceReport(advice: [for (final e in indexed) e.value], planting: planting);
  }

  // ---------------------------------------------------------------- helpers

  /// Rain on [d]: the farmer's gauge if read that day, otherwise the model.
  (double, bool) rainOn(DateTime d) {
    final g = gauge[d];
    if (g != null) return (g, true);
    return (i.weather.day(d)?.precipitationMm ?? 0, false);
  }

  /// Rain over the [days] days ending today (inclusive).
  (double, bool) rainLast(int days) {
    var sum = 0.0;
    var used = false;
    for (var k = 0; k < days; k++) {
      final (mm, g) = rainOn(today.subtract(Duration(days: k)));
      sum += mm;
      used |= g;
    }
    return (sum, used);
  }

  /// Forecast rain over the [days] days after today.
  double rainNext(int days) {
    var sum = 0.0;
    for (var k = 1; k <= days; k++) {
      sum += i.weather.day(today.add(Duration(days: k)))?.precipitationMm ?? 0;
    }
    return sum;
  }

  /// Forecast days from today on (inclusive), at most [days].
  List<DailyWeather> forecast(int days) =>
      [for (final d in i.weather.daysFrom(today)) if (d.date.difference(today).inDays < days) d];

  String mm(double v) => v < 10 ? v.toStringAsFixed(1) : v.round().toString();
  String deg(double v) => v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 1);
  String day(DateTime d) => _date.format(d);

  String nameOf(String id) {
    for (final c in i.crops) {
      if (c.id == id) return c.name;
    }
    return id;
  }

  bool isRelevant(String cropId) => i.regionCropIds.contains(cropId) || followed.containsKey(cropId);

  /// Followed, or a region crop in its growing time (planting months and the
  /// four months after, or the rainy season for summer crops).
  bool isActive(CropPlanting c) {
    if (followed.containsKey(c.id)) return true;
    if (!i.regionCropIds.contains(c.id)) return false;
    final months = c.monthsFor(band);
    if (months.isEmpty) return r.crop(c.id).summer && inSeason;
    final growing = {for (final m in months) for (var k = 0; k <= 4; k++) (m - 1 + k) % 12 + 1};
    return growing.contains(today.month);
  }

  int? daysSincePlanting(String cropId) {
    final p = followed[cropId];
    return p == null ? null : today.difference(dateOnly(p)).inDays;
  }

  Advice make(
    String key,
    Map<String, Object> values, {
    List<String> crops = const [],
    List<AdviceData> data = const [],
    bool usedGauge = false,
  }) {
    final t = r.message(key);
    final v = {...values, 'gauge': usedGauge ? r.text('gauge_note') : ''};
    return Advice(
      id: key,
      title: fill(t.title, v),
      explanation: fill(t.body, v),
      severity: t.severity,
      cropIds: crops,
      data: [
        ...data,
        if (usedGauge)
          AdviceData(r.label('gauge_days'), '${gauge.keys.where((d) => !d.isAfter(today)).length}'),
      ],
      usedGauge: usedGauge,
    );
  }

  void add(Advice a, {bool show = true}) {
    if (show) advice.add(a);
  }

  // --------------------------------------------------------------- planting

  void _planting(CropPlanting c) {
    final rule = r.crop(c.id);
    final months = c.monthsFor(band);
    final show = isRelevant(c.id);
    if (months.isEmpty) {
      planting[c.id] = const PlantingStatus(PlantingSignal.unknown);
      return;
    }
    if (c.id == 'wheat') return _wheatPlanting(c, rule, months, show);

    final window = rule.window;
    final inMonths = months.contains(today.month);
    final inWindow = inMonths && (window?.contains(today) ?? true);
    if (!inWindow) {
      final late = window?.daysPastEnd(today) ?? 0;
      if (rule.lateMessage != null && late > 0 && late <= 31) {
        final a = make(rule.lateMessage!, {'crop': c.name}, crops: [c.id]);
        planting[c.id] = PlantingStatus(PlantingSignal.late, a);
        add(a, show: show);
      } else {
        planting[c.id] = const PlantingStatus(PlantingSignal.outOfWindow);
      }
      return;
    }

    if (c.id == 'maize') return _maizePlanting(c, rule, show);
    if (c.id == 'sugar_beans') return _sugarBeansPlanting(c, rule, show);
    _summerPlanting(c, rule, show);
  }

  void _summerPlanting(CropPlanting c, CropRule rule, bool show) {
    final days = r.int_('planting_signal', 'rain_last_days');
    final need = rule.plantRainMm ?? r.num_('planting_signal', 'rain_last_mm');
    final longDays = r.int_('planting_signal', 'rain_long_days');
    final longNeed = r.num_('planting_signal', 'rain_long_mm');
    final nextDays = r.int_('planting_signal', 'next_days');
    final dryBelow = r.num_('planting_signal', 'next_days_dry_below_mm');

    final (rain, g1) = rainLast(days);
    final (rainLong, g2) = rainLast(longDays);
    final next = rainNext(nextDays);
    final enoughRain = rain >= need || rainLong >= longNeed;
    final dryAhead = next < dryBelow;
    final data = [
      AdviceData(r.label('rain_last', {'days': days}), '${mm(rain)} mm'),
      AdviceData(r.label('rain_last', {'days': longDays}), '${mm(rainLong)} mm'),
      AdviceData(r.label('rain_next', {'days': nextDays}), '${mm(next)} mm'),
    ];
    final usedGauge = g1 || g2;

    final Advice a;
    final PlantingSignal s;
    if (enoughRain && !dryAhead) {
      final shownRain = rain >= need ? rain : rainLong;
      a = make('plant_now', {'crop': c.name, 'rain': mm(shownRain), 'days': rain >= need ? days : longDays},
          crops: [c.id], data: data, usedGauge: usedGauge);
      s = PlantingSignal.plantNow;
    } else if (!enoughRain) {
      a = make('wait_for_rain', {'crop': c.name, 'rain': mm(rain), 'days': days, 'need': mm(need)},
          crops: [c.id], data: data, usedGauge: usedGauge);
      s = PlantingSignal.wait;
    } else {
      a = make('wait_dry_ahead', {'crop': c.name, 'next': mm(next), 'days': nextDays},
          crops: [c.id], data: data, usedGauge: usedGauge);
      s = PlantingSignal.wait;
    }
    planting[c.id] = PlantingStatus(s, a);
    add(a, show: show);
  }

  void _maizePlanting(CropPlanting c, CropRule rule, bool show) {
    final p = rule.planting;
    if (today.month == 10) {
      final days = (p['october_rain_days'] as num).toInt();
      final need = (p['october_rain_mm'] as num).toDouble();
      final (rain, g) = rainLast(days);
      final data = [AdviceData(r.label('rain_last', {'days': days}), '${mm(rain)} mm')];
      final go = rain > need || (i.farm?.irrigated ?? false);
      final a = make(go ? 'maize_october_go' : 'maize_october_wait',
          {'rain': mm(rain), 'days': days, 'need': mm(need)}, crops: [c.id], data: data, usedGauge: g);
      planting[c.id] = PlantingStatus(go ? PlantingSignal.plantNow : PlantingSignal.wait, a);
      add(a, show: show);
      return;
    }

    // November (or any later month inside the window).
    final need = (p['november_rain_mm'] as num).toDouble();
    final days = r.int_('planting_signal', 'rain_last_days');
    final (rain, g) = rainLast(days);
    final next = rainNext(r.int_('planting_signal', 'next_days'));
    final dryAhead = next < r.num_('planting_signal', 'next_days_dry_below_mm');
    final data = [
      AdviceData(r.label('rain_last', {'days': days}), '${mm(rain)} mm'),
      AdviceData(r.label('rain_next', {'days': r.int_('planting_signal', 'next_days')}), '${mm(next)} mm'),
    ];
    final dryPlantFrom = MonthDay.parse(p['dry_plant_from'] as String).inYear(today.year);
    // "Planting rain" since 1 November: any day-window that met the threshold.
    final hadPlantingRain = _hadPlantingRainSince(DateTime(today.year, 11, 1), days, need);

    Advice a;
    PlantingSignal s;
    if (rain > need && !dryAhead) {
      a = make('maize_november_go', {'rain': mm(rain), 'within': (p['plant_within_days'] as num).toInt()},
          crops: [c.id], data: data, usedGauge: g);
      s = PlantingSignal.plantNow;
    } else if (today.month == 11 && !today.isBefore(dryPlantFrom) && !hadPlantingRain) {
      a = make('maize_dry_plant', {'depth': p['dry_plant_depth'] as String}, crops: [c.id], data: data, usedGauge: g);
      s = PlantingSignal.plantNow;
    } else if (rain <= need) {
      a = make('wait_for_rain', {'crop': c.name, 'rain': mm(rain), 'days': days, 'need': mm(need)},
          crops: [c.id], data: data, usedGauge: g);
      s = PlantingSignal.wait;
    } else {
      a = make('wait_dry_ahead', {'crop': c.name, 'next': mm(next), 'days': r.int_('planting_signal', 'next_days')},
          crops: [c.id], data: data, usedGauge: g);
      s = PlantingSignal.wait;
    }
    planting[c.id] = PlantingStatus(s, a);
    add(a, show: show);

    // Cost of waiting: only while the advice is to wait and nothing is planted yet.
    final lossFrom = MonthDay.parse(p['loss_from'] as String).inYear(today.year);
    if (s == PlantingSignal.wait && !today.isBefore(lossFrom) && followed['maize'] == null) {
      final late = today.difference(lossFrom).inDays + 1;
      final kg = (p['loss_kg_ha_per_day'] as num).toInt();
      add(
        make('maize_cost_of_waiting', {'kg': kg, 'total': kg * late},
            crops: [c.id], data: [AdviceData(r.label('date'), day(today))]),
        show: show,
      );
    }
  }

  bool _hadPlantingRainSince(DateTime from, int windowDays, double need) {
    for (var d = from; !d.isAfter(today); d = d.add(const Duration(days: 1))) {
      var sum = 0.0;
      for (var k = 0; k < windowDays; k++) {
        final day = d.subtract(Duration(days: k));
        if (day.isBefore(from)) break;
        sum += rainOn(day).$1;
      }
      if (sum > need) return true;
    }
    return false;
  }

  void _sugarBeansPlanting(CropPlanting c, CropRule rule, bool show) {
    final days = r.int_('planting_signal', 'rain_last_days');
    final need = rule.plantRainMm ?? 35;
    final (rain, g) = rainLast(days);
    final go = rain > need || (i.farm?.irrigated ?? false);
    final a = make(go ? 'sugar_beans_go' : 'sugar_beans_wait', {'rain': mm(rain), 'days': days, 'need': mm(need)},
        crops: [c.id], data: [AdviceData(r.label('rain_last', {'days': days}), '${mm(rain)} mm')], usedGauge: g);
    planting[c.id] = PlantingStatus(go ? PlantingSignal.plantNow : PlantingSignal.wait, a);
    add(a, show: show);
  }

  void _wheatPlanting(CropPlanting c, CropRule rule, Set<int> months, bool show) {
    final window = rule.window!;
    if (window.contains(today) && months.contains(today.month)) {
      final best = DateWindow.fromJson(rule.map('best'));
      final bestNote = band?.name == rule.map('best')['band'] && best.contains(today) ? r.text('wheat_best_note') : '';
      final a = make('wheat_window', {'best': bestNote}, crops: [c.id], data: [
        if (band != null) AdviceData(r.label('band'), band!.name),
      ]);
      planting[c.id] = PlantingStatus(PlantingSignal.plantNow, a);
      add(a, show: show);
      return;
    }
    final late = window.daysPastEnd(today);
    if (late > 0 && late <= 30 && followed['wheat'] == null) {
      final kg = rule['loss_kg_ha_per_day']!.toInt();
      final a = make('wheat_late', {'kg': kg, 'total': kg * late}, crops: [c.id]);
      planting[c.id] = PlantingStatus(PlantingSignal.late, a);
      add(a, show: show);
      return;
    }
    planting[c.id] = const PlantingStatus(PlantingSignal.outOfWindow);
  }

  // ------------------------------------------------------------ rain events

  void _dryOrHeavy() {
    // Heavy rain: any forecast day >= threshold.
    final heavyDays = r.int_('heavy_rain', 'forecast_days');
    final heavy = r.num_('heavy_rain', 'day_mm');
    DailyWeather? wettest;
    for (final d in forecast(heavyDays)) {
      if ((d.precipitationMm ?? 0) >= heavy && (wettest == null || d.precipitationMm! > wettest.precipitationMm!)) {
        wettest = d;
      }
    }
    if (wettest != null) {
      add(make('heavy_rain', {'rain': mm(wettest.precipitationMm!), 'date': day(wettest.date)}, data: [
        AdviceData(r.label('rain_day'), '${mm(wettest.precipitationMm!)} mm (${day(wettest.date)})'),
      ]));
    }

    // Dry spell during the season: a run of forecast days each under the limit.
    if (!inSeason) return;
    final minDays = r.int_('dry_spell', 'min_days');
    final below = r.num_('dry_spell', 'dry_day_below_mm');
    var run = 0;
    DateTime? start;
    var best = 0;
    DateTime? bestStart;
    for (final d in i.weather.daysFrom(today)) {
      if ((d.precipitationMm ?? 0) < below) {
        if (run == 0) start = d.date;
        run++;
        if (run > best) {
          best = run;
          bestStart = start;
        }
      } else {
        run = 0;
      }
    }
    if (best >= minDays) {
      drySpellAhead = true;
      add(make('dry_spell', {'days': best, 'mm': mm(below), 'date': day(bestStart!)}, data: [
        AdviceData(r.label('dry_run'), '$best'),
      ]));
    }
  }

  void _topDressing() {
    if (!inSeason) return;
    final days = r.int_('top_dressing', 'moist_days');
    final moist = r.num_('top_dressing', 'moist_min_mm');
    final next = r.int_('top_dressing', 'next_days');
    final heavy = r.num_('top_dressing', 'heavy_day_mm');
    final (rain, g) = rainLast(days);
    var maxNext = 0.0;
    for (var k = 1; k <= next; k++) {
      maxNext = math.max(maxNext, i.weather.day(today.add(Duration(days: k)))?.precipitationMm ?? 0);
    }
    final data = [
      AdviceData(r.label('rain_last', {'days': days}), '${mm(rain)} mm'),
      AdviceData(r.label('rain_day'), '${mm(maxNext)} mm'),
    ];
    final values = {'rain': mm(rain), 'days': days, 'next': next};
    if (maxNext >= heavy) {
      add(make('topdress_heavy', {...values, 'rain': mm(maxNext)}, data: data));
    } else if (rain < moist) {
      add(make('topdress_dry', values, data: data, usedGauge: g));
    } else if (!drySpellAhead) {
      // During a forecast dry spell the dry-spell advice already says to delay top-dressing.
      add(make('topdress_good', values, data: data, usedGauge: g));
    }
  }

  void _spray() {
    final hours = r.int_('spray_window', 'hours');
    final from = DateTime(i.now.year, i.now.month, i.now.day, i.now.hour);
    final until = from.add(Duration(hours: hours));
    final window = [for (final h in i.weather.hourly) if (!h.time.isBefore(from) && h.time.isBefore(until)) h];
    if (window.isEmpty) return;
    final rain = window.fold<double>(0, (s, h) => s + (h.precipitationMm ?? 0));
    final wind = window.fold<double>(0, (s, h) => math.max(s, h.windKmh ?? 0));
    final ok = rain < r.num_('spray_window', 'max_rain_mm') && wind < r.num_('spray_window', 'max_wind_kmh');
    add(make(ok ? 'spray_good' : 'spray_bad', {'hours': hours, 'rain': mm(rain), 'wind': wind.round()}, data: [
      AdviceData(r.label('rain_hours', {'hours': hours}), '${mm(rain)} mm'),
      AdviceData(r.label('wind_hours', {'hours': hours}), '${wind.round()} km/h'),
    ]));
  }

  // ------------------------------------------------------------ temperature

  void _temperature() {
    final heatDays = forecast(r.int_('heat', 'forecast_days'));
    final coldDays = forecast(r.int_('cold', 'forecast_days'));
    final frostDays = forecast(r.int_('frost', 'forecast_days'));
    DailyWeather? hottest(List<DailyWeather> ds) =>
        ds.where((d) => d.tempMaxC != null).fold<DailyWeather?>(null, (a, d) => a == null || d.tempMaxC! > a.tempMaxC! ? d : a);
    DailyWeather? coldest(List<DailyWeather> ds) =>
        ds.where((d) => d.tempMinC != null).fold<DailyWeather?>(null, (a, d) => a == null || d.tempMinC! < a.tempMinC! ? d : a);

    final hot = hottest(heatDays);
    final cold = coldest(coldDays);
    final frostLimit = r.num_('frost', 'min_c');
    final frostCrops = {for (final c in r.rule('frost')['crops'] as List) c as String};
    final generalFrost = <String>[];
    final frostDay = coldest(frostDays);

    for (final c in i.crops) {
      if (!isActive(c)) continue;
      final rule = r.crop(c.id);

      // Heat at flowering.
      final limit = rule.heatMaxC ?? r.num_('heat', 'default_max_c');
      // "gt" means strictly above (sugar beans: > 30 °C); default is at or above.
      final strict = rule.json['heat_compare'] == 'gt';
      if (hot != null && (strict ? hot.tempMaxC! > limit : hot.tempMaxC! >= limit)) {
        add(make('heat', {
          'crop': c.name,
          'temp': deg(hot.tempMaxC!),
          'date': day(hot.date),
          'limit': deg(limit),
          'effect': rule.heatEffect ?? r.text('heat_effect_default'),
        }, crops: [c.id], data: [AdviceData(r.label('temp_max'), '${deg(hot.tempMaxC!)} °C (${day(hot.date)})')]));
      }

      // Cold at flowering (sugar beans) and slow growth (maize).
      if (cold != null) {
        final flowerMin = rule.coldFloweringMinC;
        final growthMin = rule.coldGrowthMinC;
        final data = [AdviceData(r.label('temp_min'), '${deg(cold.tempMinC!)} °C (${day(cold.date)})')];
        if (flowerMin != null && cold.tempMinC! < flowerMin) {
          add(make('cold_flowering', {'crop': c.name, 'temp': deg(cold.tempMinC!), 'date': day(cold.date), 'limit': deg(flowerMin)},
              crops: [c.id], data: data));
        } else if (growthMin != null && cold.tempMinC! < growthMin) {
          add(make('cold_growth', {'crop': c.name, 'temp': deg(cold.tempMinC!), 'date': day(cold.date), 'limit': deg(growthMin)},
              crops: [c.id], data: data));
        }
      }

      // Frost.
      if (frostCrops.contains(c.id) && frostDay != null && frostDay.tempMinC! <= frostLimit) {
        if (c.id == 'wheat' && _wheatFrostAtStage(frostDays, frostLimit)) continue;
        generalFrost.add(c.id);
      }
    }

    if (generalFrost.isNotEmpty) {
      add(make('frost', {
        'temp': deg(frostDay!.tempMinC!),
        'date': day(frostDay.date),
        'crops': generalFrost.map(nameOf).join(', '),
      }, crops: generalFrost, data: [AdviceData(r.label('temp_min'), '${deg(frostDay.tempMinC!)} °C (${day(frostDay.date)})')]));
    }

    _rainOnRipeCrops();
  }

  /// Wheat with a planting date: frost while flowering or filling grain.
  bool _wheatFrostAtStage(List<DailyWeather> days, double limit) {
    final planted = followed['wheat'];
    if (planted == null) return false;
    final rule = r.crop('wheat');
    final flowering = rule.list('flowering_days');
    final grainFrom = rule['grain_fill_from_day']!;
    for (final d in days) {
      if (d.tempMinC == null || d.tempMinC! > limit) continue;
      final age = d.date.difference(dateOnly(planted)).inDays;
      String? stage;
      if (age >= flowering[0] && age <= flowering[1]) {
        stage = r.text('stage_flowering');
      } else if (age > grainFrom) {
        stage = r.text('stage_grain_fill');
      }
      if (stage != null) {
        add(make('wheat_frost_stage', {'stage': stage, 'temp': deg(d.tempMinC!), 'date': day(d.date)}, crops: const ['wheat'], data: [
          AdviceData(r.label('temp_min'), '${deg(d.tempMinC!)} °C (${day(d.date)})'),
          AdviceData(r.label('days_since_planting'), '$age'),
        ]));
        return true;
      }
    }
    return false;
  }

  void _rainOnRipeCrops() {
    final next7 = rainNext(7);
    final wheatAge = daysSincePlanting('wheat');
    final wheat = r.crop('wheat');
    if (wheatAge != null && wheatAge >= wheat['maturity_day']! && next7 >= wheat['rain_warning_mm']!) {
      add(make('wheat_sprouting', {'rain': mm(next7)}, crops: const ['wheat'], data: [
        AdviceData(r.label('rain_next', {'days': 7}), '${mm(next7)} mm'),
        AdviceData(r.label('days_since_planting'), '$wheatAge'),
      ]));
    }
    final beanAge = daysSincePlanting('sugar_beans');
    final beans = r.crop('sugar_beans');
    if (beanAge != null &&
        beanAge >= beans['flowering_from_day']! &&
        beanAge <= beans['maturity_day']! &&
        next7 >= beans['rain_warning_mm']!) {
      add(make('sugar_beans_rain_flowering', {'rain': mm(next7)}, crops: const ['sugar_beans'], data: [
        AdviceData(r.label('rain_next', {'days': 7}), '${mm(next7)} mm'),
        AdviceData(r.label('days_since_planting'), '$beanAge'),
      ]));
    }
  }

  // --------------------------------------------------------------- seasonal

  void _seasonal() {
    final outlook = i.seasonal;
    if (outlook == null) return;
    final months = r.int_('seasonal', 'months');
    final pct = outlook.percentAnomaly(today, months);
    if (pct == null || pct > r.num_('seasonal', 'below_normal_percent')) return;
    final tolerant = [for (final c in r.rule('seasonal')['drought_tolerant_crops'] as List) c as String];
    final inRegion = tolerant.where(i.regionCropIds.contains).toList();
    final crops = inRegion.isEmpty ? tolerant : inRegion;
    add(make('seasonal_below', {
      'months': months,
      'percent': pct.round(),
      'crops': crops.map(nameOf).join(', '),
    }, crops: crops, data: [AdviceData(r.label('seasonal', {'months': months}), '${pct.round()}%')]));
  }

  // ------------------------------------------------------ wheat irrigation

  void _wheatIrrigation() {
    final farm = i.farm;
    final age = daysSincePlanting('wheat');
    if (farm == null || !farm.irrigated || age == null || age < 0) return;
    final irr = r.crop('wheat').map('irrigation');
    final emergence = (irr['assumed_emergence_day'] as num).toInt();
    final crust = [for (final v in irr['crust_break_days'] as List) (v as num).toInt()];
    final hardening = ((irr['hardening_days'] as Map)[farm.soil.name] as num).toInt();
    final crown = [for (final v in irr['crown_root_days_after_emergence'] as List) (v as num).toInt()];
    final cycle = ((irr['cycle'] as Map)[farm.soil.name] as Map).cast<String, dynamic>();
    final maturity = r.crop('wheat')['maturity_day']!.toInt();

    String instruction;
    if (age < crust[0]) {
      instruction = r.text('irr_field_capacity');
    } else if (age <= crust[1]) {
      instruction = r.text('irr_crust');
    } else if (age < emergence) {
      instruction = r.text('irr_establish');
    } else if (age < emergence + crown[0]) {
      instruction = fill(r.text('irr_hardening'), {'until': emergence + math.min(hardening, crown[0])});
    } else if (age <= emergence + crown[1]) {
      instruction = r.text('irr_crown');
    } else if (age >= maturity) {
      instruction = r.text('irr_stop');
    } else {
      final mmRange = [for (final v in cycle['mm'] as List) (v as num).toDouble()];
      final every = [for (final v in cycle['every_days'] as List) (v as num).toInt()];
      final (rain, _) = rainLast(every[0]);
      final low = math.max(0, mmRange[0] - rain).round();
      final high = math.max(0, mmRange[1] - rain).round();
      instruction = fill(r.text('irr_cycle'), {
        'mm': low == high ? '$low' : '$low–$high',
        'every': '${every[0]}–${every[1]}',
        'rain': mm(rain),
        'window': every[0],
      });
    }
    add(make('irrigation', {'day': age, 'instruction': instruction}, crops: const ['wheat'], data: [
      AdviceData(r.label('days_since_planting'), '$age'),
    ]));
  }
}
