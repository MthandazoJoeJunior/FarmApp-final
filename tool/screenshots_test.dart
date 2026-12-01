// Renders screenshots of the main screens to docs/screens/ with the real
// bundled font and fixture weather (no network). Not part of `flutter test`:
//
//   flutter test tool/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/helpers.dart';

Future<void> _loadFonts() async {
  final nunito = FontLoader('NunitoSans');
  for (final w in [400, 600, 700, 800]) {
    nunito.addFont(Future.value(ByteData.sublistView(File('assets/fonts/NunitoSans-$w.ttf').readAsBytesSync())));
  }
  await nunito.load();
  final root = Platform.environment['FLUTTER_ROOT']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

Future<void> _precacheImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await settle(tester);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });
  setUp(useInMemoryPrefs);

  for (final (mode, name) in [(ThemeMode.light, 'light'), (ThemeMode.dark, 'dark')]) {
    testWidgets('screens in $name mode', (tester) async {
      const key = Key('screen');
      final store = MemoryJsonStore();
      await seedFarm(store);
      await pumpEasyFarm(
        tester,
        settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
        themeMode: mode,
        store: store,
        boundaryKey: key,
      );

      Future<void> shot(String file) async {
        await _precacheImages(tester);
        await expectLater(find.byKey(key), matchesGoldenFile('../docs/screens/${file}_$name.png'));
      }

      Finder tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

      await shot('home');
      await tester.tap(find.byKey(const Key('weatherCard')));
      await settle(tester);
      await shot('weather');
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.tap(tab('Crops'));
      await settle(tester);
      await shot('crops');
      await tester.tap(find.text('Maize').first);
      await settle(tester);
      await shot('crop_guide_maize');
      await tester.tap(find.widgetWithText(Tab, 'Diseases'));
      await settle(tester);
      await shot('crop_guide_diseases');
      final seedTab = find.widgetWithText(Tab, 'Seed varieties');
      await tester.ensureVisible(seedTab);
      await tester.tap(seedTab);
      await settle(tester);
      await shot('seed_varieties_maize');
      await tester.tap(find
          .byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('variety_'))
          .first);
      await settle(tester);
      await shot('variety_detail');
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.tap(tab('More'));
      await settle(tester);
      await shot('more');
    });
  }
}
