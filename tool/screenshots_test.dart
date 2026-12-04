// Renders screenshots of the main screens to docs/screens/ with the real
// bundled font and fixture weather (no network). Not part of `flutter test`:
//
//   flutter test tool/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/features/growth/data/growth_repository.dart';
import 'package:easy_farm/features/growth/data/photo_service.dart';
import 'package:easy_farm/features/growth/domain/growth_models.dart';
import 'package:easy_farm/features/growth/growth_providers.dart';
import 'package:easy_farm/features/health/data/mock_health_backend.dart';
import 'package:easy_farm/features/health/domain/photo_quality.dart';
import 'package:easy_farm/features/health/health_providers.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/features/growth/growth_ui_test.dart' show behindScan, maizePlanting, reveal, tapKey;
import '../test/features/chat/chat_ui_test.dart' as chat;
import '../test/features/health/health_ui_test.dart' as health;
import '../test/helpers.dart';

/// A drawn "photo": sky, soil, a yellow ruler and a young maize plant.
class _DrawnPhoto implements PhotoSource {
  @override
  Future<Uint8List?> recoverLost() async => null;

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    final im = img.Image(width: 600, height: 800)..clear(img.ColorRgb8(170, 205, 235));
    img.fillRect(im, x1: 0, y1: 680, x2: 600, y2: 800, color: img.ColorRgb8(120, 85, 55));
    img.fillRect(im, x1: 170, y1: 440, x2: 190, y2: 680, color: img.ColorRgb8(240, 200, 40));
    for (var y = 440; y < 680; y += 40) {
      img.drawLine(im, x1: 170, y1: y, x2: 182, y2: y, color: img.ColorRgb8(30, 30, 30), thickness: 2);
    }
    img.drawLine(im, x1: 360, y1: 680, x2: 360, y2: 560, color: img.ColorRgb8(40, 130, 50), thickness: 8);
    for (final (dx, y) in [(-60, 600), (55, 590), (-45, 570), (40, 560)]) {
      img.drawLine(im, x1: 360, y1: y + 20, x2: 360 + dx, y2: y - 10, color: img.ColorRgb8(50, 150, 60), thickness: 6);
    }
    return img.encodeJpg(im, quality: 85);
  }
}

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

  testWidgets('growth check screens', (tester) async {
    const key = Key('screen');
    final store = MemoryJsonStore();
    await seedFarm(store);
    final earlier = GrowthScan(
      id: 'scan0',
      plantingId: 'pl1',
      date: DateTime(2026, 11, 13),
      plants: const [PlantMeasurement(heightCm: 6, reference: ReferenceKind.ruler30, referenceCm: 30)],
      status: GrowthStatus.noBenchmark,
      day: 7,
    );
    await GrowthRepository(store).save(GrowthState(plantings: [maizePlanting], scans: [
      earlier,
      behindScan(answers: {
        'spread': 'whole_field',
        'top_dressing': 'not_yet',
        'leaf_colour': ['yellow_v'],
        'pests': ['faw'],
        'weeds': 'heavy',
        'first_weeding': 'week6_plus',
      }).copyWith(surveyDone: true),
    ]));
    await pumpEasyFarm(
      tester,
      settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
      store: store,
      boundaryKey: key,
      overrides: [
        photoSourceProvider.overrideWithValue(_DrawnPhoto()),
        photoStoreProvider.overrideWithValue(MemoryPhotoStore()),
        photoPreparerProvider.overrideWithValue((raw) async => preparePhoto(raw)),
      ],
    );
    Future<void> shot(String file) async {
      await _precacheImages(tester);
      await expectLater(find.byKey(key), matchesGoldenFile('../docs/screens/${file}_light.png'));
    }

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Scan')));
    await settle(tester);
    await shot('scan_tab');
    await tapKey(tester, 'planting_pl1');
    await shot('growth_planting');
    await tapKey(tester, 'newGrowthCheck');
    await shot('growth_photo_guide');
    await tapKey(tester, 'takePhoto');
    await tester.binding.setSurfaceSize(null);
    await shot('growth_measure');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await reveal(tester, find.byKey(const Key('scan_scan1')));
    await tapKey(tester, 'scan_scan1');
    await shot('growth_result');
    await tapKey(tester, 'seeCauses');
    await shot('growth_causes');
  });

  testWidgets('health check screens', (tester) async {
    const key = Key('screen');
    final store = MemoryJsonStore();
    await seedFarm(store);
    await GrowthRepository(store).save(GrowthState(plantings: [maizePlanting]));
    final service = health.FakeHealthService(scenario: MockScenario.ambiguous);
    await pumpEasyFarm(
      tester,
      settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
      store: store,
      boundaryKey: key,
      overrides: [
        healthServiceProvider.overrideWithValue(service),
        photoSourceProvider.overrideWithValue(health.LeafCamera()),
        photoStoreProvider.overrideWithValue(MemoryPhotoStore()),
        photoPreparerProvider.overrideWithValue((raw) async => preparePhoto(raw)),
        photoQualityCheckerProvider.overrideWithValue((b) async => checkPhotoQuality(b)),
        shareServiceProvider.overrideWithValue(health.FakeShare()),
      ],
    );
    Future<void> shot(String file) async {
      await _precacheImages(tester);
      await expectLater(find.byKey(key), matchesGoldenFile('../docs/screens/${file}_light.png'));
    }

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Scan')));
    await settle(tester);
    await tapKey(tester, 'planting_pl1');
    await tapKey(tester, 'checkMyCropPlanting');
    await tapKey(tester, 'slot_leaf_camera');
    await health.scrollToTop(tester);
    await shot('health_capture');
    await tapKey(tester, 'sendHealthCheck');
    await shot('health_result_questions');
    await tapKey(tester, 'answer_rust_both_sides_yes');
    await reveal(tester, find.byKey(const Key('whatToDoNow')));
    await shot('health_result_advice');
    await reveal(tester, find.byKey(const Key('findExpert')));
    await tapKey(tester, 'findExpert');
    await shot('experts');
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Scan')));
    await settle(tester);
    // The Scan tab keeps its stack: back from the result and the planting page.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
    }
    await tapKey(tester, 'symptomChecker');
    await tapKey(tester, 'symptom_leaf_pustules_brick_red');
    await shot('symptom_checker');
  });

  for (final (name, online) in [('chat', null), ('chat_offline', false)]) {
    testWidgets('$name screens', (tester) async {
      const key = Key('screen');
      final store = MemoryJsonStore();
      await seedFarm(store);
      final c = await pumpEasyFarm(
        tester,
        settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
        store: store,
        boundaryKey: key,
        online: online == null ? null : Stream.value(online),
      );
      Future<void> shot(String file) async {
        await _precacheImages(tester);
        await expectLater(find.byKey(key), matchesGoldenFile('../docs/screens/${file}_light.png'));
      }

      await chat.openChat(tester);
      if (online == null) await shot('chat_empty');
      await chat.type(tester, online == null ? 'When do I put gypsum on groundnuts?' : 'How do I inoculate soya seed?');
      await tester.tap(find.byKey(const Key('chatSend')));
      await chat.waitForReply(tester, c);
      await shot(online == null ? 'chat_reply' : 'chat_offline');
    });
  }
}
