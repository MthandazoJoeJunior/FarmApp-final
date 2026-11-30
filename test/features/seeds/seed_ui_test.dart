import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/features/seeds/presentation/variety_detail_screen.dart';
import 'package:easy_farm/features/seeds/presentation/variety_finder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

const settingsIIA = AppSettings(regionId: 'IIA', onboardingDone: true);

Finder navTab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> scrollIn<T>(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(finder, find.descendant(of: find.byType(T), matching: find.byType(Scrollable)).first, const Offset(0, -300));
  await settle(tester);
}

Future<void> openSeedTab(WidgetTester tester, String crop) async {
  await tester.tap(navTab('Crops'));
  await settle(tester);
  await tester.tap(find.text(crop).first);
  await settle(tester);
  final tab = find.widgetWithText(Tab, 'Seed varieties');
  await tester.ensureVisible(tab);
  await settle(tester);
  await tester.tap(tab);
  await settle(tester);
}

void main() {
  setUp(useInMemoryPrefs);

  testWidgets('maize Seed varieties tab: top 3 picks, spread the risk, tip and sponsorship note', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    await pumpEasyFarm(tester, settings: settingsIIA, store: store);
    await openSeedTab(tester, 'Maize');

    expect(find.text('Top picks for your farm'), findsOneWidget);
    expect(find.textContaining('Matures in about'), findsWidgets);
    final list = find.byType(Scrollable).last;
    await tester.dragUntilVisible(find.text('Spread the risk'), list, const Offset(0, -300));
    expect(find.textContaining('Plant about'), findsOneWidget);
    await tester.dragUntilVisible(find.text('Buy certified seed in sealed, labelled bags from registered agro-dealers.'), list, const Offset(0, -300));
    await tester.dragUntilVisible(find.textContaining('not sponsored by any seed company'), list, const Offset(0, -300));
  });

  testWidgets('variety detail: fields, population for expected yield, no-tolerance note, agronomist and where to buy',
      (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    await pumpEasyFarm(tester, settings: settingsIIA, store: store, initialLocation: '/crops/variety/maize_sc_419');

    expect(find.byType(VarietyDetailScreen), findsOneWidget);
    expect(find.text('SC 419'), findsWidgets);
    expect(find.textContaining('Tsoko'), findsOneWidget);
    expect(find.text('For 5 t/ha: about 44,000 plants per hectare'), findsOneWidget);
    await scrollIn<VarietyDetailScreen>(tester, find.text('No variety is tolerant to Maize Lethal Necrosis (MLND).'));
    await scrollIn<VarietyDetailScreen>(tester, find.textContaining('Last checked'));
    await scrollIn<VarietyDetailScreen>(tester, find.text('Call agronomist'));
    await scrollIn<VarietyDetailScreen>(tester, find.text('Where to buy'));
  });

  testWidgets('crops without checked varieties tell the farmer who to ask', (tester) async {
    await pumpEasyFarm(tester, settings: settingsIIA);
    await tester.tap(navTab('Crops'));
    await settle(tester);
    await tester.dragUntilVisible(find.text('Sunflower'), find.byType(Scrollable).last, const Offset(0, -300));
    await tester.tap(find.text('Sunflower').first);
    await settle(tester);
    final tab = find.widgetWithText(Tab, 'Seed varieties');
    await tester.ensureVisible(tab);
    await tester.tap(tab);
    await settle(tester);
    expect(find.textContaining('Ask your agro-dealer or AGRITEX officer'), findsOneWidget);
  });

  testWidgets('variety finder: province -> district fills the region; results only fit that region', (tester) async {
    await pumpEasyFarm(tester, settings: settingsIIA);
    await tester.tap(navTab('Crops'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('openVarietyFinder')));
    await settle(tester);
    expect(find.byType(VarietyFinderScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('finderProvince')));
    await settle(tester);
    await tester.tap(find.text('Bulawayo').last);
    await settle(tester);
    await tester.tap(find.byKey(const Key('finderDistrict')));
    await settle(tester);
    await tester.tap(find.text('Bulawayo').last);
    await settle(tester);
    expect(find.text('Region 4'), findsOneWidget, reason: 'district suggests its usual region');

    await scrollIn<VarietyFinderScreen>(tester, find.textContaining(RegExp(r'^[0-9]+ variet')));
    expect(find.textContaining('SC 6'), findsNothing, reason: 'no 600-series in Region IV dryland');
    expect(find.textContaining('SC 7'), findsNothing, reason: 'no 700-series in Region IV dryland');
  });

  testWidgets('Home "What to plant now" shows the top variety for each crop', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    await pumpEasyFarm(tester, settings: settingsIIA, store: store);
    final row = find.byKey(const Key('plantNow_maize'));
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.textContaining('Try SC ')), findsOneWidget);
  });
}
