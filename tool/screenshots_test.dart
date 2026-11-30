// Renders screenshots of the main screens to docs/screens/ with the real
// bundled font. Not part of `flutter test`; run when the UI changes:
//
//   flutter test tool/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:easy_farm/app/app.dart';
import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/data/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(overrides: [
        assetBundleProvider.overrideWithValue(DiskBundle()),
        initialSettingsProvider.overrideWithValue(
          const AppSettings(regionId: 'IV', onboardingDone: true).copyWith(themeMode: mode),
        ),
      ]);
      addTearDown(container.dispose);
      const key = Key('screen');
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const RepaintBoundary(key: key, child: EasyFarmApp()),
      ));
      await settle(tester);

      Future<void> shot(String file) async {
        await _precacheImages(tester);
        await expectLater(find.byKey(key), matchesGoldenFile('../docs/screens/${file}_$name.png'));
      }

      Finder tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

      await shot('home');
      await tester.tap(tab('Crops'));
      await settle(tester);
      await shot('crops');
      await tester.tap(find.text('Maize').first);
      await settle(tester);
      await shot('crop_guide_maize');
      await tester.tap(tab('More'));
      await settle(tester);
      await shot('more');
    });
  }
}
