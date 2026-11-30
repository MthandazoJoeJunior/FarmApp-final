import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/features/farm/data/location_service.dart';
import 'package:easy_farm/features/farm/farm_providers.dart';
import 'package:easy_farm/features/farm/presentation/farm_screen.dart';
import 'package:easy_farm/features/home/home_screen.dart';
import 'package:easy_farm/features/weather/presentation/weather_screen.dart';
import 'package:easy_farm/features/weather/weather_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// Region IIA so soyabeans, maize and groundnuts are recommended.
const settingsIIA = AppSettings(regionId: 'IIA', onboardingDone: true);

/// Scrolls the list inside screen [T] until [finder] is visible.
Future<void> scrollIn<T>(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(
    finder,
    find.descendant(of: find.byType(T), matching: find.byType(Scrollable)).first,
    const Offset(0, -300),
  );
  await settle(tester);
}

void main() {
  setUp(useInMemoryPrefs);

  testWidgets('Home asks for a farm location when none is set', (tester) async {
    await pumpEasyFarm(tester, settings: settingsIIA);
    expect(find.byKey(const Key('weatherCardNoFarm')), findsOneWidget);
    expect(find.text('Set farm location'), findsOneWidget);
  });

  testWidgets('Home card shows today, next 3 days and the top advice; tap opens the weather screen',
      (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    await pumpEasyFarm(tester, settings: settingsIIA, store: store);

    expect(find.byKey(const Key('weatherCard')), findsOneWidget);
    expect(find.textContaining('Today: 29° / 16°, 2.0 mm'), findsOneWidget);
    expect(find.text('Next 3 days: 10 mm of rain'), findsOneWidget);
    expect(find.text('Maize: plant in the next 2 days'), findsOneWidget);
    expect(find.text('Updated just now'), findsOneWidget);
    // "What to plant now" follows the live signal: sorghum opens on 25 November.
    expect(find.widgetWithText(ActionChip, 'Soyabeans'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Sorghum'), findsNothing);

    await tester.tap(find.byKey(const Key('weatherCard')));
    await settle(tester);
    expect(find.byType(WeatherScreen), findsOneWidget);
    expect(find.text('Advice for your farm'), findsOneWidget);
    await scrollIn<WeatherScreen>(tester, find.text('Weather data by Open-Meteo.com (CC BY 4.0)'));
    expect(find.text('Rain over the next 3 months looks close to normal for your area.'), findsOneWidget);
  });

  testWidgets('offline with a cache: shows cached weather and how old it is', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    final source = FakeWeatherSource();
    // Cache it 5 hours before "now", then go offline.
    final early = await pumpEasyFarm(tester, settings: settingsIIA, store: store, weather: source,
        now: fixtureNow.subtract(const Duration(hours: 5)));
    early.dispose();
    source.fail = true;
    await pumpEasyFarm(tester, settings: settingsIIA, store: store, weather: source);

    expect(find.byKey(const Key('weatherCard')), findsOneWidget);
    expect(find.text('Could not update. Showing weather from 5 hours ago.'), findsOneWidget);
  });

  testWidgets('offline with no cache: clear error with retry', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    final source = FakeWeatherSource(fail: true);
    await pumpEasyFarm(tester, settings: settingsIIA, store: store, weather: source);

    expect(find.byKey(const Key('weatherCardError')), findsOneWidget);
    expect(find.text('Weather is not available. Check your internet connection and try again.'), findsOneWidget);

    source.fail = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.byKey(const Key('weatherCard')), findsOneWidget);
  });

  testWidgets('a slow network never blocks app start', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    await pumpEasyFarm(tester, settings: settingsIIA, store: store, weather: FakeWeatherSource(hang: true));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Check my crop'), findsWidgets);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('crop guide Planting tab shows a live Plant now signal', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    await pumpEasyFarm(tester, settings: settingsIIA, store: store);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Crops')));
    await settle(tester);
    await tester.tap(find.text('Soyabeans').first);
    await settle(tester);
    final card = find.byKey(const Key('plantingStatus_soyabeans'));
    await tester.ensureVisible(card);
    await settle(tester);
    expect(find.descendant(of: card, matching: find.text('Plant now')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining('hoe')), findsWidgets);
  });

  testWidgets('rain gauge reading is saved, used and the form asks before discarding', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    final container = await pumpEasyFarm(tester, settings: settingsIIA, store: store);
    await tester.tap(find.byKey(const Key('weatherCard')));
    await settle(tester);
    await scrollIn<WeatherScreen>(tester, find.text('Add reading'));
    await tester.tap(find.text('Add reading'));
    await settle(tester);

    await tester.enterText(find.byKey(const Key('rainGaugeMm')), '40');
    await settle(tester);
    await systemBack(tester);
    expect(find.text('Discard your answers?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await settle(tester);

    await tester.tap(find.text('Save reading'));
    await settle(tester);
    expect(find.byType(WeatherScreen), findsOneWidget);
    expect(container.read(rainGaugeProvider).value!.single.mm, 40);
    // Today's gauge reading (40 mm) replaces the model value in the advice.
    final maize = container.read(adviceProvider).value!.plantingFor('maize').advice!;
    expect(maize.usedGauge, isTrue);
  });

  testWidgets('farm set by district from Home; location refused falls back to district', (tester) async {
    final container = await pumpEasyFarm(tester,
        settings: settingsIIA, location: FakeLocationService(const LocationOutcome.failed(LocationFailure.denied)));
    await tester.tap(find.text('Set farm location'));
    await settle(tester);
    expect(find.byType(FarmScreen), findsOneWidget);

    // The reason is explained before the phone asks; a refusal points to the district list.
    await tester.tap(find.byKey(const Key('useMyLocation')));
    await settle(tester);
    expect(find.text('Use your location?'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(find.text('Location is off or not allowed. Choose your district instead.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // let the message time out
    await settle(tester);

    await tester.tap(find.byKey(const Key('districtDropdown')));
    await settle(tester);
    await tester.tap(find.text('Harare (Harare)').last);
    await settle(tester);
    await scrollIn<FarmScreen>(tester, find.byKey(const Key('saveFarm')));
    await tester.tap(find.byKey(const Key('saveFarm')));
    await settle(tester);

    final farm = container.read(activeFarmProvider).value!;
    expect(farm.district, 'Harare');
    expect(farm.latitude, -17.83);
    // Elevation from the weather response is saved with the farm.
    await settle(tester);
    expect(container.read(activeFarmProvider).value!.elevationM, 1484);
    expect(find.byKey(const Key('weatherCard')), findsOneWidget);
  });

  testWidgets('weather alerts are off by default and send at most one notification', (tester) async {
    final store = MemoryJsonStore();
    await seedFarm(store, testFarm.copyWith(crops: {'soyabeans': null}));
    final notes = FakeNotifications();
    await pumpEasyFarm(tester, settings: settingsIIA, store: store, notifications: notes);
    expect(notes.shown, isEmpty, reason: 'alerts are off');

    await pumpEasyFarm(tester,
        settings: settingsIIA.copyWith(weatherAlerts: true), store: store, notifications: notes);
    expect(notes.shown, hasLength(1));
    expect(notes.shown.single, startsWith('Easy Farm: Soyabeans: plant now'));
  });
}
