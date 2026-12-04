import 'dart:io';
import 'dart:typed_data';

import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/core/widgets/common.dart';
import 'package:easy_farm/features/growth/data/growth_repository.dart';
import 'package:easy_farm/features/growth/data/growth_vision_service.dart';
import 'package:easy_farm/features/growth/data/photo_service.dart';
import 'package:easy_farm/features/growth/domain/growth_models.dart';
import 'package:easy_farm/features/growth/growth_providers.dart';
import 'package:easy_farm/features/growth/presentation/measure_screen.dart';
import 'package:easy_farm/features/growth/presentation/scan_result_screen.dart';
import 'package:easy_farm/features/growth/presentation/survey_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../helpers.dart';

/// Camera/gallery that returns a small generated photo.
class FakePhotoSource implements PhotoSource {
  @override
  Future<Uint8List?> recoverLost() async => null;

  int picks = 0;

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    picks++;
    final image = img.Image(width: 600, height: 800)..clear(img.ColorRgb8(60, 150, 70));
    return img.encodeJpg(image, quality: 70);
  }
}

/// The backend cannot be reached (airplane mode).
class OfflineVision implements GrowthVisionService {
  int calls = 0;

  @override
  Future<VisionResult> analyse({
    required Uint8List jpeg,
    required int width,
    required int height,
    required String cropId,
    required ReferenceKind reference,
  }) async {
    calls++;
    throw const SocketException('airplane mode');
  }
}

class NoReferenceVision implements GrowthVisionService {
  @override
  Future<VisionResult> analyse({
    required Uint8List jpeg,
    required int width,
    required int height,
    required String cropId,
    required ReferenceKind reference,
  }) async =>
      const VisionResult(referenceFound: false);
}

// fixtureNow is 20 Nov 2026; emerged 6 Nov = day 14 (maize benchmark 15-20 cm).
final maizePlanting = Planting(
  id: 'pl1',
  cropId: 'maize',
  varietyId: null,
  varietyOther: 'SC 403',
  fieldName: 'Top field',
  plantingDate: DateTime(2026, 10, 30),
  emergenceDate: DateTime(2026, 11, 6),
  areaHa: 1.5,
);

GrowthScan behindScan({SurveyAnswers answers = const {}}) => GrowthScan(
      id: 'scan1',
      plantingId: 'pl1',
      date: fixtureNow,
      plants: const [
        PlantMeasurement(heightCm: 9, reference: ReferenceKind.ruler30, referenceCm: 30),
        PlantMeasurement(heightCm: 10, reference: ReferenceKind.ruler30, referenceCm: 30),
        PlantMeasurement(heightCm: 11, reference: ReferenceKind.ruler30, referenceCm: 30),
      ],
      status: GrowthStatus.behind,
      expectedMinCm: 15,
      expectedMaxCm: 20,
      day: 14,
      answers: answers,
    );

Future<MemoryJsonStore> seeded({List<Planting>? plantings, List<GrowthScan> scans = const [], bool farm = true}) async {
  final store = MemoryJsonStore();
  if (farm) await seedFarm(store);
  await GrowthRepository(store).save(GrowthState(plantings: plantings ?? [maizePlanting], scans: scans));
  return store;
}

Finder navTab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Scrolls the page until [f] is built and visible (lists build lazily).
Future<void> reveal(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(f);
  await settle(tester);
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await reveal(tester, f);
  await settle(tester);
  await tester.tap(f);
  await settle(tester);
}

Future<ProviderContainer> pump(
  WidgetTester tester, {
  required JsonStore store,
  GrowthVisionService? vision,
  PhotoSource? photos,
  MemoryPhotoStore? photoStore,
  String? initialLocation,
}) {
  final overrides = <Override>[
    photoSourceProvider.overrideWithValue(photos ?? FakePhotoSource()),
    photoStoreProvider.overrideWithValue(photoStore ?? MemoryPhotoStore()),
    photoPreparerProvider.overrideWithValue((raw) async => preparePhoto(raw)),
    if (vision != null) growthVisionServiceProvider.overrideWithValue(vision),
  ];
  return pumpEasyFarm(
    tester,
    settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
    store: store,
    initialLocation: initialLocation,
    overrides: overrides,
  );
}

/// Drags a handle in small steps (pan gestures need several moves).
Future<void> dragHandle(WidgetTester tester, String id, Offset by) async {
  final f = find.byKey(Key('handle_$id'));
  await tester.ensureVisible(f);
  await settle(tester);
  final gesture = await tester.startGesture(tester.getCenter(f));
  for (var i = 1; i <= 10; i++) {
    await gesture.moveBy(by / 10);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await settle(tester);
}

String textOf(WidgetTester tester, String key) => (tester.widget(find.byKey(Key(key))) as Text).data!;

void main() {
  setUp(useInMemoryPrefs);

  testWidgets('add a planting from the Scan tab', (tester) async {
    final container = await pump(tester, store: await seeded(plantings: []));
    await tester.tap(navTab('Scan'));
    await settle(tester);
    expect(find.text('No plantings yet'), findsOneWidget);

    await tapKey(tester, 'addPlanting');
    await tester.tap(find.byKey(const Key('cropField')));
    await settle(tester);
    await tester.tap(find.text('Maize').last);
    await settle(tester);
    await tester.enterText(find.byKey(const Key('fieldNameField')), 'River plot');
    await tapKey(tester, 'plantingDateField');
    await tester.tap(find.text('3'));
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tapKey(tester, 'savePlanting');

    final saved = container.read(growthProvider).requireValue.plantings.single;
    expect(saved.cropId, 'maize');
    expect(saved.fieldName, 'River plot');
    expect(saved.plantingDate, DateTime(2026, 11, 3));
    expect(saved.emergenceDate, isNull);
    expect(find.text('Maize – River plot'), findsOneWidget);
  });

  testWidgets('planting page shows what to expect today and the stage markers', (tester) async {
    await pump(tester, store: await seeded(), initialLocation: '/scan/planting/pl1');
    expect(find.text('Expected now: 15–20 cm'), findsOneWidget);
    expect(find.textContaining('Day 14 after the crop came up'), findsOneWidget);
    expect(find.textContaining('SC 403 grows to about 260 cm'), findsOneWidget);
    expect(find.text('Start checking for fall armyworm'), findsOneWidget);
  });

  testWidgets('crops without benchmarks say so instead of guessing', (tester) async {
    final wheat = Planting(id: 'w1', cropId: 'wheat', fieldName: 'Pivot', plantingDate: DateTime(2026, 11, 1));
    await pump(tester, store: await seeded(plantings: [wheat]), initialLocation: '/scan/planting/w1');
    expect(find.text('No benchmark yet for this crop'), findsOneWidget);
  });

  testWidgets('manual measurement works in airplane mode; a short crop is Behind and offers the survey',
      (tester) async {
    final vision = OfflineVision();
    final photoStore = MemoryPhotoStore();
    final container = await pump(tester, store: await seeded(), vision: vision, photoStore: photoStore);
    await tester.tap(navTab('Scan'));
    await settle(tester);
    await tapKey(tester, 'planting_pl1');
    await tapKey(tester, 'newGrowthCheck');

    // Photo guide first.
    expect(find.text('Hold a reference upright right next to the plant.'), findsOneWidget);
    expect(find.text('Measure 3–5 plants picked across the field, not just the best one.'), findsOneWidget);
    await tapKey(tester, 'takePhoto');
    expect(find.byKey(const Key('handle_plantTop')), findsOneWidget);

    // Default dots: plant 0.55 of the height, reference 0.30 -> 55 cm.
    expect(textOf(tester, 'heightResult'), 'Height: 55 cm (49.5–60.5 cm)');

    // "Place the dots for me" fails offline and says so; manual still works.
    await tapKey(tester, 'autoPlace');
    expect(vision.calls, 1);
    expect(find.text("Couldn't reach Easy Farm. Place the dots by hand."), findsOneWidget);

    // Drag the plant top down to the soil line: a much shorter plant.
    await dragHandle(tester, 'plantTop', const Offset(0, 230));
    final h = double.parse(RegExp(r'Height: ([\d.]+) cm').firstMatch(textOf(tester, 'heightResult'))![1]!);
    expect(h, lessThan(12));

    await tapKey(tester, 'leafPlus');
    await tapKey(tester, 'leafPlus');
    expect(textOf(tester, 'leafCount'), '2');
    await tapKey(tester, 'savePlant');
    expect(find.text('Try to measure 3–5 plants across the field.'), findsOneWidget);
    await tapKey(tester, 'finishCheck');

    expect(find.byType(ScanResultScreen), findsOneWidget);
    final scan = container.read(growthProvider).requireValue.scans.single;
    expect(scan.status, GrowthStatus.behind);
    expect(scan.day, 14);
    expect(scan.plants.single.leafCount, 2);
    expect(photoStore.files.keys.single, scan.plants.single.photoPath);
    expect(find.descendant(of: find.byKey(const Key('resultCard')), matching: find.text('Behind')), findsOneWidget);
    expect(find.byKey(const Key('startSurvey')), findsOneWidget);
  });

  testWidgets('no reference found by the online helper -> ask for a retake', (tester) async {
    await pump(tester, store: await seeded(), vision: NoReferenceVision(), initialLocation: '/scan/planting/pl1/measure');
    await tapKey(tester, 'takePhoto');
    await tapKey(tester, 'autoPlace');
    expect(find.textContaining('Please retake it with the whole reference in view'), findsOneWidget);
  });

  testWidgets('the mocked backend only pre-places the dots; the farmer still confirms', (tester) async {
    await pump(tester, store: await seeded(), initialLocation: '/scan/planting/pl1/measure');
    await tapKey(tester, 'takePhoto');
    await tapKey(tester, 'autoPlace');
    expect(find.text('Dots placed. Check them and move any that are wrong.'), findsOneWidget);
    expect(find.byKey(const Key('savePlant')), findsOneWidget);
  });

  testWidgets('custom reference needs a length before the camera opens', (tester) async {
    await pump(tester, store: await seeded(), initialLocation: '/scan/planting/pl1/measure');
    await tapKey(tester, 'ref_custom');
    expect(tester.widget<FilledButton>(find.byKey(const Key('takePhoto'))).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('referenceLength')), '40');
    await settle(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('takePhoto'))).onPressed, isNotNull);
  });

  testWidgets('leaving the measurement with a measured plant asks before discarding', (tester) async {
    await pump(tester, store: await seeded(), initialLocation: '/scan/planting/pl1');
    await tapKey(tester, 'newGrowthCheck');
    await tapKey(tester, 'takePhoto');
    // Back from the photo returns to the guide without asking.
    await systemBack(tester);
    expect(find.byKey(const Key('takePhoto')), findsOneWidget);
    expect(find.text('Discard your answers?'), findsNothing);

    await tapKey(tester, 'takePhoto');
    await tapKey(tester, 'savePlant');
    await systemBack(tester);
    expect(find.text('Discard your answers?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await settle(tester);
    expect(find.byType(MeasureScreen), findsOneWidget);
  });

  group('survey', () {
    String progress(WidgetTester tester) => textOf(tester, 'surveyProgress');

    testWidgets('back goes to the previous question; leaving asks to save or discard', (tester) async {
      final container =
          await pump(tester, store: await seeded(scans: [behindScan()]), initialLocation: '/scan/check/scan1');
      await tapKey(tester, 'startSurvey');
      expect(find.byType(SurveyScreen), findsOneWidget);
      expect(progress(tester), 'Question 1 of 10');
      // What the app already knows is shown first.
      expect(find.byKey(const Key('knownCard')), findsOneWidget);
      expect(find.textContaining('Variety: SC 403'), findsOneWidget);
      expect(find.textContaining('Planted 30 Oct 2026 (21 days ago)'), findsOneWidget);

      await tapKey(tester, 'option_spread_whole_field');
      await tapKey(tester, 'nextQuestion');
      expect(progress(tester), 'Question 2 of 10');
      await tapKey(tester, 'option_top_dressing_not_yet');

      // System back -> previous question, answer kept.
      await systemBack(tester);
      expect(progress(tester), 'Question 1 of 10');
      expect(find.byType(SurveyScreen), findsOneWidget);

      // Back on the first question -> save or discard.
      await systemBack(tester);
      expect(find.text('Leave the questions?'), findsOneWidget);
      await tester.tap(find.text('Save and leave'));
      await settle(tester);
      expect(find.byType(ScanResultScreen), findsOneWidget);
      var saved = container.read(growthProvider).requireValue.scan('scan1')!;
      expect(saved.answers, {'spread': 'whole_field', 'top_dressing': 'not_yet'});
      expect(find.text('Continue the questions'), findsOneWidget);

      // Change an answer, then discard: the saved answers stay as they were.
      await tapKey(tester, 'startSurvey');
      await tapKey(tester, 'option_spread_patches');
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.tap(find.text('Discard'));
      await settle(tester);
      saved = container.read(growthProvider).requireValue.scan('scan1')!;
      expect(saved.answers['spread'], 'whole_field');
    });

    testWidgets('answers lead to the top 3 likely causes, an AGRITEX contact and the chat', (tester) async {
      final container =
          await pump(tester, store: await seeded(scans: [behindScan()]), initialLocation: '/scan/check/scan1');
      await tapKey(tester, 'startSurvey');

      Future<void> answer(List<String> options) async {
        for (final o in options) {
          await tapKey(tester, o);
        }
        await tapKey(tester, 'nextQuestion');
      }

      await answer(['option_spread_whole_field']); // where
      await answer(['option_basal_type_compound', 'option_top_dressing_not_yet']); // fertiliser
      await answer(['option_seed_source_certified']); // seed
      await answer(['option_leaf_colour_yellow_v']); // leaves
      await answer(['option_pests_faw']); // pests
      await answer(['option_weeds_heavy', 'option_first_weeding_week6_plus']); // weeds
      await tapKey(tester, 'skipQuestion'); // water
      await tapKey(tester, 'skipQuestion'); // stand
      await tapKey(tester, 'skipQuestion'); // count
      expect(progress(tester), 'Question 10 of 10');
      expect(find.text('See likely causes'), findsOneWidget);
      await answer(['option_liming_recent']); // soil -> finish

      for (final id in ['fall_armyworm', 'maize_late_weeding', 'nitrogen_no_topdress']) {
        await reveal(tester, find.byKey(Key('cause_$id')));
        expect(find.byKey(Key('cause_$id')), findsOneWidget, reason: id);
        if (id == 'maize_late_weeding') expect(find.textContaining('up to half of the maize yield'), findsOneWidget);
      }
      expect(find.byKey(const Key('cause_heavy_weeds')), findsNothing, reason: 'same group as late weeding');
      final scan = container.read(growthProvider).requireValue.scan('scan1')!;
      expect(scan.surveyDone, isTrue);
      expect(scan.causes, ['fall_armyworm', 'maize_late_weeding', 'nitrogen_no_topdress']);
      expect(scan.answers['pests'], ['faw']);

      // Always ends with a human expert and the chat.
      await reveal(tester, find.byType(DisclaimerBanner));
      expect(find.byType(DisclaimerBanner), findsOneWidget);
      await tapKey(tester, 'contactAgritex');
      expect(find.text('AGRITEX officer for Harare'), findsOneWidget);

      await tester.tap(navTab('Scan'));
      await settle(tester);
      await tapKey(tester, 'askChat');
      expect(find.byKey(const Key('chatContextCard')), findsOneWidget);
      expect(find.textContaining('Maize, Top field, 20 Nov 2026: Behind'), findsOneWidget);
      expect(find.textContaining('Possible fall armyworm'), findsOneWidget);
    });

    testWidgets('soyabeans get the nodule question; maize does not', (tester) async {
      final soy = Planting(
        id: 'pl1',
        cropId: 'soyabeans',
        fieldName: 'Back',
        plantingDate: DateTime(2026, 10, 20),
        emergenceDate: DateTime(2026, 10, 26),
      );
      await pump(tester,
          store: await seeded(plantings: [soy], scans: [behindScan()]), initialLocation: '/scan/check/scan1/survey');
      expect(progress(tester), 'Question 1 of 11');
      for (var i = 0; i < 10; i++) {
        await tapKey(tester, 'skipQuestion');
      }
      expect(find.byKey(const Key('question_nodules')), findsOneWidget);
      expect(find.text('Dig up 5 plants with their roots. Cut a few of the small round nodules on the roots in half.'),
          findsOneWidget);
    });
  });
}
