import 'dart:convert';
import 'dart:io';

import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/data/models/crop.dart';
import 'package:easy_farm/data/models/region.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

final crops = CropCatalog.fromJson(jsonDecode(File('assets/data/crops.json').readAsStringSync()) as Map<String, dynamic>);
final regions = RegionCatalog.fromJson(jsonDecode(File('assets/data/regions.json').readAsStringSync()) as Map<String, dynamic>);

Finder navTab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> openGuide(WidgetTester tester, String crop) async {
  await tester.tap(navTab('Crops'));
  await settle(tester);
  final tile = find.text(crop).first;
  await tester.dragUntilVisible(tile, find.byType(Scrollable).last, const Offset(0, -200));
  await settle(tester);
  await tester.tap(tile);
  await settle(tester);
}

void main() {
  setUp(useInMemoryPrefs);

  group('1. no placeholder text in any crop guide', () {
    const fillers = {'tips', 'weeds', 'diseases', 'type of fertilizer'};
    test('every crop, every region: only real content is shown', () {
      for (final crop in crops.crops) {
        for (final region in [null, ...regions.regions]) {
          for (final s in crop.guideFor(region?.guideKey).visibleSections) {
            expect(fillers, isNot(contains(s.body.trim().toLowerCase())), reason: '${crop.id} ${region?.id}: ${s.title}');
            if (crop.id != 'maize') {
              expect(s.body, isNot(contains('Maize is best planted')), reason: '${crop.id} ${region?.id}');
            }
          }
        }
      }
    });

    testWidgets('groundnuts in Region IV (no regional guide) shows Seed Co facts, not filler', (tester) async {
      await pumpEasyFarm(tester, settings: const AppSettings(regionId: 'IV', onboardingDone: true));
      await openGuide(tester, 'Groundnuts');
      expect(find.textContaining('Maize is best planted'), findsNothing);
      expect(find.text('Tips'), findsNothing);
      expect(find.text('When and how to plant'), findsOneWidget);
      expect(find.textContaining('before the end of November'), findsWidgets);
    });
  });

  group('2. crop grid and crop guide agree on planting status', () {
    Future<void> check(WidgetTester tester, {required bool withFarm, required String expected}) async {
      final store = MemoryJsonStore();
      if (withFarm) await seedFarm(store);
      await pumpEasyFarm(tester,
          settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
          store: store,
          weather: FakeWeatherSource(fixture: 'dry_spell'));
      await tester.tap(navTab('Crops'));
      await settle(tester);
      final tileChip = find.byKey(const Key('tileStatus_maize'));
      final tileLabel = tileChip.evaluate().isEmpty
          ? null
          : (find.descendant(of: tileChip, matching: find.byType(Text)).evaluate().single.widget as Text).data;
      expect(tileLabel, expected);
      await tester.tap(find.text('Maize').first);
      await settle(tester);
      final card = find.byKey(const Key('plantingStatus_maize'));
      expect(find.descendant(of: card, matching: find.text(expected)), findsOneWidget);
    }

    testWidgets('with weather: maize says Wait in both places during a forecast dry spell', (tester) async {
      // 20 November is a maize planting month on the calendar, but dry days are forecast, so the weather says Wait.
      await check(tester, withFarm: true, expected: 'Wait');
    });

    testWidgets('without a farm: calendar "Planting time" in both places', (tester) async {
      await check(tester, withFarm: false, expected: 'Planting time');
    });
  });

  group('3. guide is summarised into three tabs, each ending with its sources', () {
    testWidgets('How to grow ends with Seed Co document pages', (tester) async {
      await pumpEasyFarm(tester, settings: const AppSettings(regionId: 'IV', onboardingDone: true));
      await openGuide(tester, 'Sorghum');
      final list = find.byType(Scrollable).last;
      await tester.dragUntilVisible(find.byKey(const Key('tabSources')), list, const Offset(0, -400));
      expect(find.textContaining('Seed Co Farmers Guide – Grain Crops, page 32, 33'), findsOneWidget);
    });
  });

  group('4. disease photos', () {
    test('every photo exists on disk and has an author, licence and source', () {
      for (final c in crops.crops) {
        for (final d in c.diseases) {
          final img = d.image;
          if (img == null) continue;
          expect(File(img.asset).existsSync(), isTrue, reason: img.asset);
          expect(img.author, isNotEmpty);
          expect(img.license, isNotEmpty);
          expect(img.sourceUrl, startsWith('https://commons.wikimedia.org/'));
        }
      }
      final withPhotos = [for (final c in crops.crops) for (final d in c.diseases) if (d.image != null) d.id];
      expect(withPhotos, hasLength(12));
    });

    testWidgets('maize Diseases tab shows the photo with its credit', (tester) async {
      await pumpEasyFarm(tester, settings: const AppSettings(regionId: 'IIA', onboardingDone: true));
      await openGuide(tester, 'Maize');
      await tester.tap(find.widgetWithText(Tab, 'Diseases'));
      await settle(tester);
      final card = find.byKey(const Key('disease_grey_leaf_spot'));
      expect(find.descendant(of: card, matching: find.byType(Image)), findsOneWidget);
      expect(find.descendant(of: card, matching: find.textContaining('Daren Mueller')), findsOneWidget);
    });
  });
}
