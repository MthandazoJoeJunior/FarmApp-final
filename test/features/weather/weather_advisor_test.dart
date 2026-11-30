import 'dart:convert';
import 'dart:io';

import 'package:easy_farm/data/models/crop.dart';
import 'package:easy_farm/features/farm/domain/farm.dart';
import 'package:easy_farm/features/weather/data/crop_planting.dart';
import 'package:easy_farm/features/weather/domain/advice.dart';
import 'package:easy_farm/features/weather/domain/weather_advisor.dart';
import 'package:easy_farm/features/weather/domain/weather_models.dart';
import 'package:easy_farm/features/weather/domain/weather_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../tool/make_weather_fixtures.dart' show build;

final rules = WeatherRules(jsonDecode(File('assets/data/weather_rules.json').readAsStringSync()) as Map<String, dynamic>);
final crops = cropPlantingsFrom(
    CropCatalog.fromJson(jsonDecode(File('assets/data/crops.json').readAsStringSync()) as Map<String, dynamic>));
final advisor = WeatherAdvisor(rules);

WeatherSnapshot fixture(String name) => WeatherSnapshot.fromOpenMeteo(
    jsonDecode(File('test/fixtures/weather/$name.json').readAsStringSync()) as Map<String, dynamic>);

/// Region IIA crops (regions.json).
const regionTwo = {'wheat', 'maize', 'groundnuts', 'sorghum', 'soyabeans'};

Farm farm({
  Map<String, DateTime?> crops = const {},
  bool irrigated = false,
  SoilType soil = SoilType.sand,
  double? elevation,
}) =>
    Farm(id: 'f', name: 'Test farm', latitude: -17.82, longitude: 31.05, crops: crops, irrigated: irrigated, soil: soil, elevationM: elevation);

AdviceReport run(
  WeatherSnapshot w, {
  required DateTime now,
  Farm? f,
  Set<String> region = regionTwo,
  List<RainGaugeReading> gauge = const [],
  SeasonalOutlook? seasonal,
}) =>
    advisor.evaluate(AdvisorInput(
      now: now,
      weather: w,
      crops: crops,
      farm: f ?? farm(),
      regionCropIds: region,
      gauge: gauge,
      seasonal: seasonal,
    ));

/// A 30-day snapshot (14 past, today, 15 ahead) built in code.
WeatherSnapshot snap(
  DateTime today, {
  List<double>? rain,
  double tmax = 28,
  double tmin = 16,
  Map<int, double> maxOn = const {},
  Map<int, double> minOn = const {},
  double elevation = 1484,
}) =>
    WeatherSnapshot.fromOpenMeteo(build(
      today: today,
      elevation: elevation,
      rain: rain ?? List.filled(30, 0),
      tmax: [for (var i = 0; i < 30; i++) maxOn[i - 14] ?? tmax],
      tmin: [for (var i = 0; i < 30; i++) minOn[i - 14] ?? tmin],
    ));

/// Rain list where [last7] is spread over the 7 days ending today and
/// [next10] over the 10 days after today.
List<double> rainOf({double last7 = 0, double next10 = 0, double before = 0}) => [
      for (var i = 0; i < 30; i++)
        if (i < 8)
          before / 8
        else if (i <= 14)
          last7 / 7
        else if (i <= 24)
          next10 / 10
        else
          0,
    ];

Iterable<String> ids(AdviceReport r) => r.advice.map((a) => a.id);
Advice? find(AdviceReport r, String id, [String? crop]) {
  for (final a in r.advice) {
    if (a.id == id && (crop == null || a.cropIds.contains(crop))) return a;
  }
  return null;
}

final nov20 = DateTime(2026, 11, 20, 10);

void main() {
  group('Open-Meteo parsing', () {
    test('real forecast response', () {
      final w = fixture('open_meteo_forecast');
      expect(w.daily, hasLength(30));
      expect(w.hourly, hasLength(30 * 24));
      expect(w.elevationM, 1484);
      expect(w.daily.first.precipitationMm, 4.1);
      expect(w.daily.first.windMaxKmh, 13.9);
    });

    test('real seasonal response and anomaly percent', () {
      final s = SeasonalOutlook.fromOpenMeteo(
          jsonDecode(File('test/fixtures/weather/open_meteo_seasonal.json').readAsStringSync()) as Map<String, dynamic>);
      expect(s.months, hasLength(6));
      // Nov–Jan: anomaly -63 mm on a normal of 449.7 mm.
      expect(s.percentAnomaly(DateTime(2026, 11, 20), 3), closeTo(-14.0, 0.1));
      expect(s.percentAnomaly(DateTime(2027, 3, 1), 3), isNull, reason: 'not enough months');
    });
  });

  group('wet week fixture', () {
    final r = run(fixture('wet_week'), now: nov20);

    test('planting signal: plant now for maize, soyabeans and groundnuts', () {
      expect(r.plantingFor('maize').signal, PlantingSignal.plantNow);
      expect(r.plantingFor('maize').advice!.id, 'maize_november_go');
      expect(r.plantingFor('soyabeans').signal, PlantingSignal.plantNow);
      expect(r.plantingFor('groundnuts').signal, PlantingSignal.plantNow);
    });

    test('no planting advice outside the window (sorghum starts end of November, wheat is winter)', () {
      expect(r.plantingFor('sorghum').signal, PlantingSignal.outOfWindow);
      expect(r.plantingFor('wheat').signal, PlantingSignal.outOfWindow);
      expect(find(r, 'plant_now', 'sorghum'), isNull);
    });

    test('spray and top-dressing windows are good; no warnings', () {
      expect(ids(r), containsAll(['spray_good', 'topdress_good']));
      expect(ids(r), isNot(contains('dry_spell')));
      expect(ids(r), isNot(contains('heavy_rain')));
      expect(ids(r), isNot(contains('maize_cost_of_waiting')));
    });

    test('every advice has a title, a filled sentence and the data it used', () {
      for (final a in r.advice) {
        expect(a.title, isNotEmpty);
        expect(a.explanation, isNot(contains('{')), reason: a.id);
        expect(a.title, isNot(contains('{')), reason: a.id);
        expect(a.data, isNotEmpty, reason: a.id);
      }
    });

    test('rain gauge readings replace model rain and are mentioned', () {
      final withGauge = run(fixture('wet_week'), now: nov20, gauge: [
        RainGaugeReading(date: DateTime(2026, 11, 15), mm: 0),
        RainGaugeReading(date: DateTime(2026, 11, 17), mm: 0),
      ]);
      final soy = withGauge.plantingFor('soyabeans');
      expect(soy.signal, PlantingSignal.wait);
      expect(soy.advice!.usedGauge, isTrue);
      expect(soy.advice!.explanation, contains('rain gauge'));
      expect(soy.advice!.explanation, contains('12 mm'));
      expect(soy.advice!.data.map((d) => d.label), contains('Days from your rain gauge'));
      // With the gauge there has been no planting rain since 1 November, so maize should be dry planted.
      expect(withGauge.plantingFor('maize').advice!.id, 'maize_dry_plant');
    });

    test('maize: waiting after the first week of November shows the cost (13 days x 50 kg)', () {
      final r = run(snap(nov20, rain: rainOf(before: 32, last7: 10, next10: 30)), now: nov20);
      expect(r.plantingFor('maize').signal, PlantingSignal.wait);
      expect(find(r, 'maize_cost_of_waiting')!.explanation, contains('650 kg/ha'));
    });
  });

  group('dry spell fixture', () {
    final r = run(fixture('dry_spell'), now: nov20);

    test('warns of the dry spell first, with mulching advice', () {
      expect(r.top!.id, 'dry_spell');
      expect(r.top!.severity, AdviceSeverity.actNow);
      expect(r.top!.explanation, contains('Pfumvudza'));
      expect(r.top!.explanation, startsWith('16 days'));
    });

    test('planting waits because the next 10 days look dry', () {
      expect(r.plantingFor('maize').advice!.id, 'wait_dry_ahead');
      expect(r.plantingFor('soyabeans').advice!.id, 'wait_dry_ahead');
    });

    test('does not say "good time to top-dress" during a dry spell', () {
      expect(ids(r), isNot(contains('topdress_good')));
    });

    test('no dry-spell warning outside the rainy season', () {
      final winter = run(snap(DateTime(2026, 7, 10, 10)), now: DateTime(2026, 7, 10, 10));
      expect(ids(winter), isNot(contains('dry_spell')));
    });
  });

  group('heavy rain fixture', () {
    final r = run(fixture('heavy_rain'), now: nov20);

    test('warns about the 65 mm day', () {
      final a = find(r, 'heavy_rain')!;
      expect(a.severity, AdviceSeverity.actNow);
      expect(a.explanation, contains('65 mm'));
      expect(a.explanation, contains('drainage'));
    });

    test('top-dressing waits for heavy rain to pass and spraying is not advised', () {
      expect(ids(r), contains('topdress_heavy'));
      expect(ids(r), contains('spray_bad'));
      expect(ids(r), isNot(contains('spray_good')));
    });
  });

  group('frost fixture', () {
    final now = DateTime(2026, 7, 10, 10);
    final f = farm(crops: {'wheat': DateTime(2026, 5, 1), 'potatoes': null}, irrigated: true);
    final r = run(fixture('frost'), now: now, f: f, region: const {'maize', 'potatoes', 'peas'});

    test('wheat gets a specific frost-at-flowering warning (day 72)', () {
      final a = find(r, 'wheat_frost_stage')!;
      expect(a.title, 'Wheat: frost at flowering');
      expect(a.explanation, contains('1 °C'));
    });

    test('other frost-sensitive crops get the general frost warning', () {
      final a = find(r, 'frost')!;
      expect(a.cropIds, ['potatoes']);
      expect(a.explanation, contains('Potatoes'));
    });

    test('wheat irrigation helper gives the cycle for sandy soil', () {
      final a = find(r, 'irrigation')!;
      expect(a.title, 'Wheat irrigation: day 70');
      expect(a.explanation, contains('30–35 mm every 7–9 days'));
    });

    test('grain fill stage after day 90', () {
      final late = run(fixture('frost'), now: now, f: farm(crops: {'wheat': DateTime(2026, 4, 1)}));
      expect(find(late, 'wheat_frost_stage')!.title, 'Wheat: frost at filling grain');
    });

    test('no warning when the low stays above 2 °C', () {
      final mild = run(snap(now, tmin: 4), now: now, f: f, region: const {'potatoes'});
      expect(ids(mild), isNot(contains('frost')));
      expect(ids(mild), isNot(contains('wheat_frost_stage')));
    });
  });

  group('planting rules per crop', () {
    test('soyabeans need 30 mm where maize needs 25', () {
      final r = run(snap(nov20, rain: rainOf(last7: 27, next10: 30)), now: nov20);
      expect(r.plantingFor('maize').signal, PlantingSignal.plantNow);
      expect(r.plantingFor('soyabeans').signal, PlantingSignal.wait);
      expect(r.plantingFor('soyabeans').advice!.explanation, contains('30 mm'));
    });

    test('40 mm in 15 days also counts as planting rain', () {
      final r = run(snap(nov20, rain: rainOf(last7: 10, before: 32, next10: 30)), now: nov20);
      expect(r.plantingFor('soyabeans').signal, PlantingSignal.plantNow);
    });

    test('soyabeans after mid-December and groundnuts after November are late', () {
      final dec20 = DateTime(2026, 12, 20, 10);
      expect(run(snap(dec20, rain: rainOf(last7: 40, next10: 40)), now: dec20).plantingFor('soyabeans').signal,
          PlantingSignal.late);
      final dec5 = DateTime(2026, 12, 5, 10);
      final g = run(snap(dec5, rain: rainOf(last7: 40, next10: 40)), now: dec5).plantingFor('groundnuts');
      expect(g.signal, PlantingSignal.late);
      expect(g.advice!.id, 'groundnuts_late');
    });

    test('sorghum opens at the end of November', () {
      final nov26 = DateTime(2026, 11, 26, 10);
      expect(run(snap(nov26, rain: rainOf(last7: 30, next10: 30)), now: nov26).plantingFor('sorghum').signal,
          PlantingSignal.plantNow);
    });

    test('maize in October needs more than 50 mm in 3 days, or irrigation', () {
      final oct15 = DateTime(2026, 10, 15, 10);
      List<double> threeDay(double mm) => [for (var i = 0; i < 30; i++) i >= 12 && i <= 14 ? mm / 3 : 0];
      expect(run(snap(oct15, rain: threeDay(55)), now: oct15).plantingFor('maize').advice!.id, 'maize_october_go');
      expect(run(snap(oct15, rain: threeDay(40)), now: oct15).plantingFor('maize').advice!.id, 'maize_october_wait');
      expect(run(snap(oct15, rain: threeDay(0)), now: oct15, f: farm(irrigated: true)).plantingFor('maize').signal,
          PlantingSignal.plantNow);
    });

    test('maize: dry plant if no planting rain by the second week of November', () {
      final nov10 = DateTime(2026, 11, 10, 10);
      final r = run(snap(nov10), now: nov10);
      expect(r.plantingFor('maize').advice!.id, 'maize_dry_plant');
      expect(r.plantingFor('maize').advice!.explanation, contains('5–6 cm'));
      final nov5 = DateTime(2026, 11, 5, 10);
      final early = run(snap(nov5), now: nov5);
      expect(early.plantingFor('maize').signal, PlantingSignal.wait);
      expect(ids(early), isNot(contains('maize_cost_of_waiting')), reason: 'loss counts from 8 November');
    });

    test('sugar beans need more than 35 mm or irrigation, and only in their months', () {
      final feb10 = DateTime(2027, 2, 10, 10);
      final follow = farm(crops: {'sugar_beans': null});
      expect(run(snap(feb10, rain: rainOf(last7: 36)), now: feb10, f: follow).plantingFor('sugar_beans').signal,
          PlantingSignal.plantNow);
      expect(run(snap(feb10, rain: rainOf(last7: 20)), now: feb10, f: follow).plantingFor('sugar_beans').signal,
          PlantingSignal.wait);
      expect(
          run(snap(feb10), now: feb10, f: farm(crops: {'sugar_beans': null}, irrigated: true))
              .plantingFor('sugar_beans')
              .signal,
          PlantingSignal.plantNow);
      expect(run(snap(nov20), now: nov20, f: follow).plantingFor('sugar_beans').signal, PlantingSignal.outOfWindow);
    });

    test('sugar beans: rain forecast at flowering or maturity', () {
      final now = DateTime(2027, 3, 20, 10);
      final r = run(snap(now, rain: rainOf(next10: 20)), now: now, f: farm(crops: {'sugar_beans': DateTime(2027, 1, 20)}));
      expect(find(r, 'sugar_beans_rain_flowering'), isNotNull);
    });

    test('wheat: window, best fortnight on the highveld, cost of planting late', () {
      final may5 = DateTime(2026, 5, 5, 10);
      expect(run(snap(may5), now: may5).plantingFor('wheat').advice!.explanation, contains('first two weeks of May'));
      final apr20 = DateTime(2026, 4, 20, 10);
      final mid = run(snap(apr20, elevation: 1000), now: apr20).plantingFor('wheat');
      expect(mid.signal, PlantingSignal.plantNow);
      expect(mid.advice!.explanation, isNot(contains('first two weeks')));
      final jun10 = DateTime(2026, 6, 10, 10);
      final late = run(snap(jun10), now: jun10).plantingFor('wheat');
      expect(late.signal, PlantingSignal.late);
      expect(late.advice!.explanation, contains('500 kg/ha'));
    });

    test('wheat: rain on mature grain', () {
      final now = DateTime(2026, 9, 20, 10);
      final r = run(snap(now, rain: rainOf(next10: 20)), now: now, f: farm(crops: {'wheat': DateTime(2026, 5, 10)}));
      expect(find(r, 'wheat_sprouting')!.severity, AdviceSeverity.actNow);
    });
  });

  group('spray and top-dressing windows', () {
    test('calm and dry hours are a good spray window', () {
      expect(ids(run(fixture('wet_week'), now: nov20)), contains('spray_good'));
    });

    test('top-dressing waits when the soil is dry', () {
      expect(ids(run(snap(nov20, rain: rainOf(next10: 30)), now: nov20)), contains('topdress_dry'));
    });
  });

  group('temperature rules', () {
    test('maize heat stress at 38 °C, not at 37.9 °C', () {
      final dec10 = DateTime(2026, 12, 10, 10);
      expect(find(run(snap(dec10, maxOn: {3: 38}), now: dec10), 'heat', 'maize'), isNotNull);
      expect(find(run(snap(dec10, maxOn: {3: 37.9}), now: dec10), 'heat', 'maize'), isNull);
    });

    test('sugar beans: above 30 °C, and below 15 °C at flowering', () {
      final now = DateTime(2027, 3, 1, 10);
      final f = farm(crops: {'sugar_beans': DateTime(2027, 1, 15)});
      expect(find(run(snap(now, maxOn: {2: 30}), now: now, f: f), 'heat', 'sugar_beans'), isNull);
      expect(find(run(snap(now, maxOn: {2: 30.5}), now: now, f: f), 'heat', 'sugar_beans'), isNotNull);
      expect(find(run(snap(now, minOn: {2: 14}), now: now, f: f), 'cold_flowering', 'sugar_beans'), isNotNull);
    });

    test('other crops use 35 °C until an agronomist sets a value', () {
      final dec10 = DateTime(2026, 12, 10, 10);
      final r = run(snap(dec10, maxOn: {2: 35}), now: dec10);
      expect(find(r, 'heat', 'sorghum'), isNotNull);
      expect(find(r, 'heat', 'maize'), isNull, reason: 'maize threshold is 38 °C');
    });

    test('maize growth slows below 10 °C', () {
      final dec10 = DateTime(2026, 12, 10, 10);
      expect(find(run(snap(dec10, minOn: {1: 9}), now: dec10), 'cold_growth', 'maize'), isNotNull);
    });
  });

  group('seasonal outlook', () {
    SeasonalOutlook outlook(double anomalyPct) => SeasonalOutlook([
          for (var m = 0; m < 6; m++)
            SeasonalMonth(
              month: DateTime(2026, 11 + m),
              meanMm: 100 * (1 + anomalyPct / 100),
              anomalyMm: 100 * anomalyPct / 100,
            ),
        ]);

    test('clearly below normal recommends drought-tolerant crops for the region', () {
      final r = run(snap(nov20), now: nov20, seasonal: outlook(-30), region: const {'maize', 'sorghum', 'millet'});
      final a = find(r, 'seasonal_below')!;
      expect(a.explanation, contains('-30%'));
      expect(a.cropIds, ['sorghum', 'millet']);
    });

    test('near normal gives no advice (real Harare outlook is -14%)', () {
      final real = SeasonalOutlook.fromOpenMeteo(
          jsonDecode(File('test/fixtures/weather/open_meteo_seasonal.json').readAsStringSync()) as Map<String, dynamic>);
      expect(ids(run(snap(nov20), now: nov20, seasonal: real)), isNot(contains('seasonal_below')));
    });
  });

  group('wheat irrigation helper', () {
    final now = DateTime(2026, 6, 1, 10);
    String step(DateTime planted, {SoilType soil = SoilType.sand}) =>
        find(run(snap(now), now: now, f: farm(crops: {'wheat': planted}, irrigated: true, soil: soil)), 'irrigation')!
            .explanation;

    test('follows the stages from the Wheat Growers Guide', () {
      expect(step(now), contains('field capacity'));
      expect(step(now.subtract(const Duration(days: 4))), contains('break any crust'));
      expect(step(now.subtract(const Duration(days: 12))), contains('Hardening'));
      expect(step(now.subtract(const Duration(days: 22))), contains('crown roots'));
      expect(step(now.subtract(const Duration(days: 40)), soil: SoilType.clay), contains('40–45 mm every 10–14 days'));
      expect(step(now.subtract(const Duration(days: 130))), contains('neck below the ear'));
    });

    test('rain is taken off the cycle amount', () {
      final r = run(snap(now, rain: rainOf(last7: 14)), now: now,
          f: farm(crops: {'wheat': now.subtract(const Duration(days: 40))}, irrigated: true));
      expect(find(r, 'irrigation')!.explanation, contains('16–21 mm'));
    });

    test('only for irrigated farms', () {
      final r = run(snap(now), now: now, f: farm(crops: {'wheat': now.subtract(const Duration(days: 40))}));
      expect(find(r, 'irrigation'), isNull);
    });
  });

  group('engine basics', () {
    test('most urgent advice comes first', () {
      final r = run(fixture('heavy_rain'), now: nov20);
      final ranks = r.advice.map((a) => a.severity.rank).toList();
      expect(ranks, orderedEquals([...ranks]..sort((a, b) => b.compareTo(a))));
    });

    test('altitude band picks planting months', () {
      final beans = crops.firstWhere((c) => c.id == 'sugar_beans');
      expect(beans.monthsFor(AltitudeBand.highveld), {1, 2});
      expect(beans.monthsFor(AltitudeBand.lowveld), {2, 3});
      expect(beans.monthsFor(null), {1, 2, 3});
      expect(bandForElevation(850), AltitudeBand.lowveld);
      expect(bandForElevation(1100), AltitudeBand.middleveld);
      expect(bandForElevation(1484), AltitudeBand.highveld);
    });

    test('crops not in the region and not followed get a status but no advice card', () {
      final r = run(fixture('wet_week'), now: nov20, region: const {'maize'});
      expect(r.plantingFor('soyabeans').signal, PlantingSignal.plantNow);
      expect(find(r, 'plant_now', 'soyabeans'), isNull);
    });
  });
}
