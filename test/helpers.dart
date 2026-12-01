import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:easy_farm/app/app.dart';
import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/notifications/notification_service.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/data/providers.dart';
import 'package:easy_farm/features/farm/data/farm_repository.dart';
import 'package:easy_farm/features/farm/data/location_service.dart';
import 'package:easy_farm/features/farm/domain/farm.dart';
import 'package:easy_farm/features/content/content_updates.dart';
import 'package:easy_farm/features/farm/farm_providers.dart';
import 'package:easy_farm/features/health/health_providers.dart';
import 'package:easy_farm/features/weather/data/weather_repository.dart';
import 'package:easy_farm/features/weather/weather_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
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

/// Which bundle pumpEasyFarm uses by default; integration_test sets rootBundle.
AssetBundle Function() defaultTestBundle = DiskBundle.new;

void useInMemoryPrefs() {
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
}

/// The date the weather fixtures are built around.
final fixtureNow = DateTime(2026, 11, 20, 10);

Map<String, dynamic> fixtureJson(String name) =>
    jsonDecode(File('test/fixtures/weather/$name.json').readAsStringSync()) as Map<String, dynamic>;

/// Weather source that serves a fixture, can fail, or can hang.
class FakeWeatherSource implements WeatherSource {
  FakeWeatherSource({this.fixture = 'wet_week', this.fail = false, this.hang = false});

  String fixture;
  bool fail;
  bool hang;
  int calls = 0;

  @override
  Future<Map<String, dynamic>> forecast(double latitude, double longitude) async {
    calls++;
    if (hang) return Completer<Map<String, dynamic>>().future;
    if (fail) throw const SocketException('offline');
    return fixtureJson(fixture);
  }

  @override
  Future<Map<String, dynamic>> seasonal(double latitude, double longitude) async {
    if (fail) throw const SocketException('offline');
    return fixtureJson('open_meteo_seasonal');
  }
}

class FakeLocationService implements LocationService {
  FakeLocationService([this.outcome = const LocationOutcome.success(-17.83, 31.05)]);

  final LocationOutcome outcome;

  @override
  Future<LocationOutcome> current() async => outcome;
}

class FakeNotifications implements NotificationService {
  final shown = <String>[];

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> show({required String title, required String body}) async => shown.add('$title: $body');
}

const testFarm = Farm(id: 'f1', name: 'Test farm', latitude: -17.82, longitude: 31.05, district: 'Harare');

/// Saves [farm] as the active farm in [store].
Future<void> seedFarm(JsonStore store, [Farm farm = testFarm]) =>
    FarmRepository(store).save(FarmsState(farms: [farm], activeId: farm.id));

/// Pumps the whole app with the given settings and fakes for weather,
/// storage, location and notifications.
Future<ProviderContainer> pumpEasyFarm(
  WidgetTester tester, {
  AppSettings settings = setUpSettings,
  String? initialLocation,
  Size size = const Size(1080, 2340),
  ThemeMode? themeMode,
  JsonStore? store,
  FakeWeatherSource? weather,
  LocationService? location,
  NotificationService? notifications,
  DateTime? now,
  Key? boundaryKey,
  List<Override> overrides = const [],
  Stream<bool>? online,
  AssetBundle? bundle,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [
    // On a device (integration_test) the real bundle is passed in; files on disk otherwise.
    assetBundleProvider.overrideWithValue(bundle ?? defaultTestBundle()),
    initialSettingsProvider.overrideWithValue(
      themeMode == null ? settings : settings.copyWith(themeMode: themeMode),
    ),
    jsonStoreProvider.overrideWithValue(store ?? MemoryJsonStore()),
    weatherSourceProvider.overrideWithValue(weather ?? FakeWeatherSource()),
    locationServiceProvider.overrideWithValue(location ?? FakeLocationService()),
    notificationServiceProvider.overrideWithValue(notifications ?? FakeNotifications()),
    clockProvider.overrideWithValue(() => now ?? fixtureNow),
    // No connectivity plugin in tests: no change events unless a test sends some.
    onlineProvider.overrideWith((ref) => online ?? const Stream<bool>.empty()),
    retryTickProvider.overrideWithValue(null),
    // No background content check in tests (it starts a timer in live mode).
    contentUpdateRunnerProvider.overrideWithValue(null),
    ...overrides,
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: boundaryKey == null
        ? EasyFarmApp(initialLocation: initialLocation)
        : RepaintBoundary(key: boundaryKey, child: EasyFarmApp(initialLocation: initialLocation)),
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
