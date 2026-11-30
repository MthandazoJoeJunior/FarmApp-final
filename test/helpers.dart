import 'dart:io';

import 'package:easy_farm/app/app.dart';
import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/data/providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Reads the JSON data files straight from disk so loading finishes inside
/// the fake-async test clock.
class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => SynchronousFuture(ByteData.sublistView(File(key).readAsBytesSync()));

  @override
  Future<String> loadString(String key, {bool cache = true}) => SynchronousFuture(File(key).readAsStringSync());
}

const setUpSettings = AppSettings(regionId: 'IV', onboardingDone: true);

void useInMemoryPrefs() {
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
}

/// Pumps the whole app with the given settings.
Future<ProviderContainer> pumpEasyFarm(
  WidgetTester tester, {
  AppSettings settings = setUpSettings,
  String? initialLocation,
  Size size = const Size(1080, 2340),
  ThemeMode? themeMode,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [
    assetBundleProvider.overrideWithValue(DiskBundle()),
    initialSettingsProvider.overrideWithValue(
      themeMode == null ? settings : settings.copyWith(themeMode: themeMode),
    ),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: EasyFarmApp(initialLocation: initialLocation),
  ));
  await settle(tester);
  return container;
}

/// pumpAndSettle that tolerates endless animations (e.g. loading skeletons).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (!tester.binding.hasScheduledFrame) break;
  }
}

/// Presses the Android system back button.
Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

/// Records SystemNavigator.pop calls (app exit).
List<String> recordPlatformCalls() {
  final calls = <String>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      calls.add(call.method);
      return null;
    },
  );
  addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, null));
  return calls;
}
