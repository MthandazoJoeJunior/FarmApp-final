import 'package:easy_farm/features/weather/domain/advice.dart';
import 'package:easy_farm/features/weather/domain/alert_policy.dart';
import 'package:flutter_test/flutter_test.dart';

const plantMaize = Advice(id: 'plant_now', title: 'Maize: plant now', explanation: 'x', severity: AdviceSeverity.good, cropIds: ['maize']);
const dry = Advice(id: 'dry_spell', title: 'Dry spell ahead', explanation: '12 days from Mon', severity: AdviceSeverity.actNow);

AdviceReport report({bool plant = false, bool drySpell = false}) => AdviceReport(
      advice: [if (drySpell) dry, if (plant) plantMaize],
      planting: {
        'maize': plant ? const PlantingStatus(PlantingSignal.plantNow, plantMaize) : const PlantingStatus(PlantingSignal.wait),
      },
    );

void main() {
  final day1 = DateTime(2026, 11, 20, 8);
  final day2 = DateTime(2026, 11, 21, 8);

  test('notifies when the signal turns to plant now for a followed crop', () {
    final first = decideAlert(report: report(), followedCrops: {'maize'}, previous: const AlertState(), now: day1);
    expect(first.advice, isNull);
    final second = decideAlert(report: report(plant: true), followedCrops: {'maize'}, previous: first.state, now: day2);
    expect(second.advice!.title, 'Maize: plant now');
  });

  test('does not repeat while the signal stays plant now', () {
    final a = decideAlert(report: report(plant: true), followedCrops: {'maize'}, previous: const AlertState(), now: day1);
    final b = decideAlert(report: report(plant: true), followedCrops: {'maize'}, previous: a.state, now: day2);
    expect(a.advice, isNotNull);
    expect(b.advice, isNull);
  });

  test('ignores crops the farmer does not follow', () {
    expect(decideAlert(report: report(plant: true), followedCrops: const {}, previous: const AlertState(), now: day1).advice,
        isNull);
  });

  test('at most one notification a day', () {
    final a = decideAlert(report: report(drySpell: true), followedCrops: {'maize'}, previous: const AlertState(), now: day1);
    expect(a.advice, same(dry));
    final b = decideAlert(report: report(plant: true, drySpell: true), followedCrops: {'maize'}, previous: a.state, now: day1);
    expect(b.advice, isNull);
  });

  test('the same dry spell is not sent twice', () {
    final a = decideAlert(report: report(drySpell: true), followedCrops: const {}, previous: const AlertState(), now: day1);
    final b = decideAlert(report: report(drySpell: true), followedCrops: const {}, previous: a.state, now: day2);
    expect(b.advice, isNull);
  });

  test('state survives a JSON round trip', () {
    final a = decideAlert(report: report(drySpell: true), followedCrops: {'maize'}, previous: const AlertState(), now: day1);
    final restored = AlertState.fromJson(a.state.toJson());
    expect(restored.lastSentDay, a.state.lastSentDay);
    expect(restored.sentEvents, a.state.sentEvents);
    expect(restored.signals, {'maize': 'wait'});
  });
}
