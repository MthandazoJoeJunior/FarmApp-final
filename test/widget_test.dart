import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plant_app/app/app.dart';
import 'package:plant_app/data/providers.dart';
import 'package:plant_app/features/crop_guides/crop_guide_screen.dart';
import 'package:plant_app/features/home/region_home_screen.dart';
import 'package:plant_app/features/region/region_select_screen.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Reads the JSON data files straight from disk so loading finishes inside
/// the fake-async test clock.
class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      SynchronousFuture(ByteData.sublistView(File(key).readAsBytesSync()));

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      SynchronousFuture(File(key).readAsStringSync());
}

Widget _app({String initialLocation = '/'}) => ProviderScope(
      overrides: [assetBundleProvider.overrideWithValue(_DiskBundle())],
      child: EasyFarmApp(initialLocation: initialLocation),
    );

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(finder, findsWidgets, reason: 'timed out waiting');
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('starts on region selection titled Easy Farm', (tester) async {
    await tester.pumpWidget(_app());
    await _pumpUntilFound(tester, find.text('Estimate Region '));

    expect(find.byType(RegionSelectScreen), findsOneWidget);
    expect(find.text('Easy Farm'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('picking a province estimates the region and Next opens it', (tester) async {
    await tester.pumpWidget(_app());
    await _pumpUntilFound(tester, find.text('Estimate Region '));

    await tester.tap(find.byKey(const Key('provinceDropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bulawayo Province').last);
    await tester.pumpAndSettle();
    expect(find.text('Estimate Region 4'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await _pumpUntilFound(tester, find.text('Region 4'));
    expect(find.byType(RegionHomeScreen), findsOneWidget);
    for (final crop in ['MAIZE', 'SORGHUM', 'MILLET']) {
      expect(find.text('$crop\n', findRichText: true), findsOneWidget, reason: crop);
    }
  });

  testWidgets('region crop guide reads from crops.json and Back returns to the region', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(initialLocation: '/region/IV/crop/maize'));
    await _pumpUntilFound(tester, find.text('Planting Dates'));

    expect(find.byType(CropGuideScreen), findsOneWidget);
    expect(find.text('Maize'), findsOneWidget);
    expect(find.text('Seed Types'), findsOneWidget);
    expect(find.text('Farm calculators'), findsOneWidget);

    await tester.tap(find.text('Planting Dates'));
    await tester.pumpAndSettle();
    expect(find.textContaining('November planting'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Back'), 200);
    await tester.tap(find.text('Back'));
    await _pumpUntilFound(tester, find.text('Region 4'));
    expect(find.byType(RegionHomeScreen), findsOneWidget);
  });
}
