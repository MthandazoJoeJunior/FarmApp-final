import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:easy_farm/core/config/app_config.dart';
import 'package:easy_farm/core/network/api_client.dart';
import 'package:easy_farm/core/network/device_auth.dart';
import 'package:easy_farm/core/network/outbox.dart';
import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/data/providers.dart';
import 'package:easy_farm/features/growth/data/growth_repository.dart';
import 'package:easy_farm/features/growth/data/photo_service.dart';
import 'package:easy_farm/features/growth/growth_providers.dart';
import 'package:easy_farm/features/onboarding/onboarding_screen.dart';
import 'package:easy_farm/features/privacy/privacy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'health/health_ui_test.dart' show planting;

class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) =>
      throw DioException(requestOptions: o, type: DioExceptionType.connectionError);

  @override
  void close({bool force = false}) {}
}

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
  await settle(tester);
  await tester.tap(find.text('Settings'));
  await settle(tester);
}

Future<void> deleteEverything(WidgetTester tester) async {
  final tile = find.byKey(const Key('deleteMyData'));
  await tester.scrollUntilVisible(tile, 300, scrollable: find.byType(Scrollable).first);
  await tester.tap(tile);
  await settle(tester);
  expect(find.textContaining('It cannot be undone'), findsOneWidget);
  await tester.tap(find.byKey(const Key('confirmDeleteData')));
  await settle(tester);
}

void main() {
  setUp(useInMemoryPrefs);

  testWidgets('"Delete my data" wipes the phone and returns to the welcome screens', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    await GrowthRepository(store).save(GrowthState(plantings: [planting]));
    final photos = MemoryPhotoStore();
    await photos.save('p.jpg', Uint8List(3));
    final c = await pumpEasyFarm(
      tester,
      settings: const AppSettings(regionId: 'IIA', onboardingDone: true, privacyAccepted: privacyVersion),
      store: store,
      overrides: [photoStoreProvider.overrideWithValue(photos)],
    );
    await openSettings(tester);
    await deleteEverything(tester);

    expect(store.data, isEmpty);
    expect(photos.files, isEmpty);
    expect(c.read(appSettingsProvider).regionId, isNull);
    expect(c.read(appSettingsProvider).privacyAccepted, isNull);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Your data was deleted.'), findsOneWidget);
  });

  testWidgets('offline: the server deletion waits in the outbox with the old device token', (tester) async {
    final store = MemoryJsonStore();
    await DeviceAuth(store).saveToken('old-device-token');
    const live = AppConfig(apiBaseUrl: 'https://api.easyfarm.test', useMocks: false);
    final api = ApiClient(live, dio: Dio()..httpClientAdapter = _Offline(), deviceAuth: DeviceAuth(store));
    await pumpEasyFarm(
      tester,
      settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
      store: store,
      overrides: [
        appConfigProvider.overrideWithValue(live),
        apiClientProvider.overrideWithValue(api),
        photoStoreProvider.overrideWithValue(MemoryPhotoStore()),
      ],
    );
    await openSettings(tester);
    await deleteEverything(tester);

    final queued = await Outbox(store, api).items();
    expect(queued.single.method, 'DELETE');
    expect(queued.single.path, '/v1/device/data');
    expect(queued.single.headers['X-Device-Token'], 'old-device-token');
    expect(await DeviceAuth(store).token(), isNull, reason: 'everything else is gone');
    expect(find.textContaining('when you are back online'), findsOneWidget);
  });

  testWidgets('the privacy policy opens from About and from Settings', (tester) async {
    await pumpEasyFarm(tester);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
    await settle(tester);
    await tester.tap(find.text('About Easy Farm'));
    await settle(tester);
    final link = find.byKey(const Key('aboutPrivacy'));
    await tester.scrollUntilVisible(link, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(link);
    await settle(tester);
    expect(find.text('Privacy policy'), findsWidgets);
    expect(find.text('Who is responsible'), findsOneWidget);
    expect(find.textContaining('Cyber and Data Protection Act'), findsOneWidget);
  });

  test('the policy covers what Google Play\'s Data safety form asks', () {
    final text = DiskBundle().loadString('assets/legal/privacy_policy.md');
    expect(text, completes);
    text.then((t) {
      for (final s in ['location', 'Photos', 'chat', 'Delete my data', 'POTRAZ', 'do not sell', 'deleted', 'HTTPS']) {
        expect(t.toLowerCase(), contains(s.toLowerCase()), reason: s);
      }
    });
  });
}
