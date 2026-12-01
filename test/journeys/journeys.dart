// The five main journeys, end to end through the real app with fakes for the
// network, camera, location and notifications. Run by journeys_test.dart
// (flutter test) and by integration_test/app_journeys_test.dart (on a phone).
import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/features/chat/chat_screen.dart';
import 'package:easy_farm/features/crop_guides/crop_guide_screen.dart';
import 'package:easy_farm/features/growth/data/photo_service.dart';
import 'package:easy_farm/features/growth/growth_providers.dart';
import 'package:easy_farm/features/growth/presentation/causes_screen.dart';
import 'package:easy_farm/features/health/domain/photo_quality.dart';
import 'package:easy_farm/features/health/health_providers.dart';
import 'package:easy_farm/features/home/home_screen.dart';
import 'package:easy_farm/features/seeds/presentation/variety_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../features/chat/chat_ui_test.dart' as chat;
import '../features/growth/growth_ui_test.dart' as growth;
import '../features/health/health_ui_test.dart' as health;
import '../helpers.dart';

/// Records links the app opens (calls, WhatsApp, web) instead of leaving the app.
class FakeUrlLauncher extends Fake with MockPlatformInterfaceMixin implements UrlLauncherPlatform {
  final opened = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }

  @override
  Future<bool> launch(String url, {required bool useSafariVC, required bool useWebView, required bool enableJavaScript,
      required bool enableDomStorage, required bool universalLinksOnly, required Map<String, String> headers, String? webOnlyWindowName}) async {
    opened.add(url);
    return true;
  }
}

Finder navTab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> reveal(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(f);
  await settle(tester);
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await reveal(tester, f);
  await tester.tap(f);
  await settle(tester);
}

/// 1. Onboarding -> consent -> region -> Home advice.
Future<void> onboardingToHomeAdvice(WidgetTester tester) async {
  await pumpEasyFarm(tester, settings: const AppSettings());
  await tester.tap(find.text('Skip'));
  await settle(tester);
  await tapKey(tester, 'acceptPrivacy');
  await tester.scrollUntilVisible(find.text('Region 2A'), 200);
  await tester.tap(find.text('Region 2A'));
  await settle(tester);
  await tester.tap(find.text('Use this region'));
  await settle(tester);
  expect(find.byType(HomeScreen), findsOneWidget);
  expect(find.text('Region 2A'), findsOneWidget);
  // Advice for the region: what to plant now, with a variety to try.
  await reveal(tester, find.byKey(const Key('plantNow_maize')));
  expect(find.byKey(const Key('plantNow_maize')), findsOneWidget);
}

/// 2. Crop guide -> seed picks -> variety details.
Future<void> cropGuideToSeedPicks(WidgetTester tester) async {
  await pumpEasyFarm(tester, settings: const AppSettings(regionId: 'IIA', onboardingDone: true));
  await tester.tap(navTab('Crops'));
  await settle(tester);
  await tester.tap(find.text('Maize').first);
  await settle(tester);
  expect(find.byType(CropGuideScreen), findsOneWidget);
  final tab = find.widgetWithText(Tab, 'Seed varieties');
  await tester.ensureVisible(tab);
  await tester.tap(tab);
  await settle(tester);
  expect(find.text('Top picks for your farm'), findsOneWidget);
  await tester.tap(find
      .byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('variety_'))
      .first);
  await settle(tester);
  expect(find.byType(VarietyDetailScreen), findsOneWidget);
}

/// 3. Growth check -> behind -> survey -> remediation.
Future<void> growthCheckToRemediation(WidgetTester tester) async {
  final store = await growth.seeded();
  await growth.pump(tester, store: store, vision: growth.OfflineVision());
  await tester.tap(navTab('Scan'));
  await settle(tester);
  await tapKey(tester, 'planting_pl1');
  await tapKey(tester, 'newGrowthCheck');
  await tapKey(tester, 'takePhoto');
  await growth.dragHandle(tester, 'plantTop', const Offset(0, 230));
  await tapKey(tester, 'savePlant');
  await tapKey(tester, 'finishCheck');
  expect(find.descendant(of: find.byKey(const Key('resultCard')), matching: find.text('Behind')), findsOneWidget);
  await tapKey(tester, 'startSurvey');
  await tapKey(tester, 'option_spread_whole_field');
  await tapKey(tester, 'nextQuestion');
  await tapKey(tester, 'option_top_dressing_not_yet');
  await tapKey(tester, 'nextQuestion');
  await tapKey(tester, 'nextQuestion'); // seed: skipped
  await tapKey(tester, 'option_leaf_colour_yellow_v');
  // Questions 4 to 10, then "See likely causes".
  for (var i = 0; i < 7; i++) {
    await tapKey(tester, 'nextQuestion');
  }
  expect(find.byType(CausesScreen), findsOneWidget);
  await reveal(tester, find.byKey(const Key('cause_nitrogen_no_topdress')));
  expect(find.byKey(const Key('cause_nitrogen_no_topdress')), findsOneWidget);
  await reveal(tester, find.byKey(const Key('contactAgritex')));
  expect(find.byKey(const Key('contactAgritex')), findsOneWidget);
}

/// 4. Health check -> result -> call an expert.
Future<void> healthCheckToCallExpert(WidgetTester tester, FakeUrlLauncher links) async {
  final h = health.Harness();
  await h.pump(tester);
  await h.runCheck(tester);
  expect(find.textContaining('grey leaf spot'), findsWidgets);
  await tapKey(tester, 'findExpert');
  final seedCo = find.byKey(const Key('expert_seed_co'));
  await reveal(tester, seedCo);
  await tester.tap(find.descendant(of: seedCo, matching: find.text('Call')));
  await settle(tester);
  expect(links.opened, contains('tel:+263242308881'));
}

/// 5. Chat question -> action chip -> back to the chat.
Future<void> chatToActionAndBack(WidgetTester tester) async {
  final store = MemoryJsonStore();
  final c = await chat.pump(tester, store: store, overrides: [
    photoStoreProvider.overrideWithValue(MemoryPhotoStore()),
    photoQualityCheckerProvider.overrideWithValue((b) async => checkPhotoQuality(b)),
  ]);
  await chat.openChat(tester);
  await chat.type(tester, 'When do I put gypsum on groundnuts?');
  await tester.tap(find.byKey(const Key('chatSend')));
  await chat.waitForReply(tester, c);
  await tester.tap(find.byKey(const Key('action_/crops/groundnuts')));
  await settle(tester);
  expect(find.byType(CropGuideScreen), findsOneWidget);
  await systemBack(tester);
  expect(find.byType(ChatScreen), findsOneWidget);
  expect(chat.history(c), hasLength(2));
}

/// Registers the journeys as tests.
void journeys() {
  late FakeUrlLauncher links;
  setUp(() {
    useInMemoryPrefs();
    links = FakeUrlLauncher();
    UrlLauncherPlatform.instance = links;
  });

  testWidgets('onboarding -> region -> Home advice', onboardingToHomeAdvice);
  testWidgets('crop guide -> seed picks', cropGuideToSeedPicks);
  testWidgets('growth check -> behind -> survey -> remediation', growthCheckToRemediation);
  testWidgets('health check -> result -> call expert', (t) => healthCheckToCallExpert(t, links));
  testWidgets('chat question -> action chip -> back to chat', chatToActionAndBack);
}
