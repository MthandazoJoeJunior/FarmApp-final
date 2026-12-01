import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/features/crop_guides/crop_guide_screen.dart';
import 'package:easy_farm/features/crop_guides/crops_screen.dart';
import 'package:easy_farm/features/home/home_screen.dart';
import 'package:easy_farm/features/onboarding/onboarding_screen.dart';
import 'package:easy_farm/features/privacy/privacy.dart';
import 'package:easy_farm/features/region/region_picker_screen.dart';
import 'package:easy_farm/features/support/help_support_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> openMaizeGuide(WidgetTester tester) async {
  await tester.tap(navTab('Crops'));
  await settle(tester);
  await tester.tap(find.text('Maize').first);
  await settle(tester);
  expect(find.byType(CropGuideScreen), findsOneWidget);
}

void main() {
  setUp(useInMemoryPrefs);

  group('first launch', () {
    testWidgets('onboarding -> region picker -> Home, and the region is remembered', (tester) async {
      final container = await pumpEasyFarm(tester, settings: const AppSettings());
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('Easy Farm'), findsOneWidget);

      await tester.tap(find.text('Skip'));
      await settle(tester);
      // Consent comes before anything is chosen or sent.
      expect(find.byType(ConsentScreen), findsOneWidget);
      expect(find.text('Your data and Easy Farm'), findsOneWidget);
      await tester.tap(find.byKey(const Key('acceptPrivacy')));
      await settle(tester);
      expect(container.read(appSettingsProvider).privacyAccepted, privacyVersion);
      expect(find.byType(RegionPickerScreen), findsOneWidget);

      // A province narrows the list; Matabeleland South only has IV and V.
      await tester.tap(find.byKey(const Key('provinceDropdown')));
      await settle(tester);
      await tester.tap(find.text('Matabeleland South').last);
      await settle(tester);
      expect(find.text('Region 5'), findsOneWidget);
      expect(find.text('Region 1'), findsNothing);

      await tester.tap(find.text('Region 5'));
      await settle(tester);
      await tester.tap(find.text('Use this region'));
      await settle(tester);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(container.read(appSettingsProvider).regionId, 'V');
      expect(container.read(appSettingsProvider).onboardingDone, isTrue);
    });

    testWidgets('returning user skips onboarding and lands on Home', (tester) async {
      await pumpEasyFarm(tester);
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Easy Farm'), findsOneWidget);
      expect(find.text('Region 4'), findsOneWidget);
    });
  });

  group('tabs and back button', () {
    testWidgets('switching tabs keeps each tab\'s stack', (tester) async {
      await pumpEasyFarm(tester);
      await openMaizeGuide(tester);

      await tester.tap(navTab('More'));
      await settle(tester);
      await tester.tap(find.text('Settings'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);

      await tester.tap(navTab('Crops'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Maize guide'), findsOneWidget);

      await tester.tap(navTab('More'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
    });

    testWidgets('back from a crop guide returns to the crop grid (system back and app bar arrow)',
        (tester) async {
      await pumpEasyFarm(tester);
      await openMaizeGuide(tester);

      await systemBack(tester);
      expect(find.byType(CropGuideScreen), findsNothing);
      expect(find.byType(CropsScreen), findsOneWidget);

      await tester.tap(find.text('Maize').first);
      await settle(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(CropsScreen), findsOneWidget);
    });

    testWidgets('back on a tab root other than Home goes to Home', (tester) async {
      final calls = recordPlatformCalls();
      await pumpEasyFarm(tester);
      await tester.tap(navTab('Crops'));
      await settle(tester);

      await systemBack(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(calls, isNot(contains('SystemNavigator.pop')));
    });

    testWidgets('back on Home needs two presses to exit', (tester) async {
      final calls = recordPlatformCalls();
      await pumpEasyFarm(tester);

      await systemBack(tester);
      expect(find.text('Press back again to exit Easy Farm'), findsOneWidget);
      expect(calls, isNot(contains('SystemNavigator.pop')));

      await systemBack(tester);
      expect(calls, contains('SystemNavigator.pop'));
    });

    testWidgets('discard dialog appears when leaving a form with typed answers', (tester) async {
      await pumpEasyFarm(tester);
      await tester.tap(navTab('More'));
      await settle(tester);
      await tester.tap(find.text('Help & Support'));
      await settle(tester);

      // The form sits below the FAQ and links.
      await tester.scrollUntilVisible(find.widgetWithText(TextField, 'Your name'), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.enterText(find.widgetWithText(TextField, 'Your name'), 'Tendai');
      await settle(tester);
      await systemBack(tester);
      expect(find.text('Discard your answers?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await settle(tester);
      expect(find.byType(HelpSupportScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.text('Discard your answers?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await settle(tester);
      expect(find.byType(HelpSupportScreen), findsNothing);
    });

    testWidgets('empty form leaves without asking', (tester) async {
      await pumpEasyFarm(tester);
      await tester.tap(navTab('More'));
      await settle(tester);
      await tester.tap(find.text('Help & Support'));
      await settle(tester);
      await systemBack(tester);
      expect(find.text('Discard your answers?'), findsNothing);
      expect(find.byType(HelpSupportScreen), findsNothing);
    });

    testWidgets('region picker opened from Home returns to Home with the new region', (tester) async {
      final container = await pumpEasyFarm(tester);
      await tester.tap(find.byKey(const Key('regionChip')));
      await settle(tester);
      expect(find.byType(RegionPickerScreen), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Region 2A'), 200);
      await tester.tap(find.text('Region 2A'));
      await settle(tester);
      await tester.tap(find.text('Use this region'));
      await settle(tester);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Region 2A'), findsOneWidget);
      expect(container.read(appSettingsProvider).regionId, 'IIA');
    });
  });

  group('crops', () {
    testWidgets('crop guide has three tabs and keeps the original text', (tester) async {
      await pumpEasyFarm(tester);
      await openMaizeGuide(tester);
      for (final t in ['How to grow', 'Diseases', 'Seed varieties']) {
        expect(find.widgetWithText(Tab, t), findsOneWidget, reason: t);
      }
      expect(find.text('When and how to plant'), findsOneWidget);
      expect(find.textContaining('November planting'), findsWidgets);
      // The original guide text is folded under "More from the Easy Farm guide", not lost.
      await tester.ensureVisible(find.text('More from the Easy Farm guide').first);
      await settle(tester);
      await tester.tap(find.text('More from the Easy Farm guide').first);
      await settle(tester);
      expect(find.textContaining('December planting - low yields'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(Tab, 'Diseases'));
      await settle(tester);
      await tester.tap(find.widgetWithText(Tab, 'Diseases'));
      await settle(tester);
      expect(find.text('Grey Leaf Spot'), findsOneWidget);
    });
  });
}
