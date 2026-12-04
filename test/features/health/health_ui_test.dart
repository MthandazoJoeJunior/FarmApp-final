import 'dart:async';
import 'dart:typed_data';

import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/core/widgets/common.dart';
import 'package:easy_farm/features/growth/data/growth_repository.dart';
import 'package:easy_farm/features/growth/data/photo_service.dart';
import 'package:easy_farm/features/growth/domain/growth_models.dart';
import 'package:easy_farm/features/growth/growth_providers.dart';
import 'package:easy_farm/features/growth/presentation/measure_screen.dart';
import 'package:easy_farm/features/health/data/health_service.dart';
import 'package:easy_farm/features/health/data/mock_health_backend.dart';
import 'package:easy_farm/features/health/data/share_service.dart';
import 'package:easy_farm/features/health/domain/health_models.dart';
import 'package:easy_farm/features/health/domain/photo_quality.dart';
import 'package:easy_farm/features/health/health_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../helpers.dart';

/// A sharp, leafy photo (passes the quality checks) or a flat one (blurry).
class LeafCamera implements PhotoSource {
  @override
  Future<Uint8List?> recoverLost() async => null;

  LeafCamera({this.flat = false});

  bool flat;
  int picks = 0;

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    picks++;
    final im = img.Image(width: 400, height: 300);
    for (final p in im) {
      final stripe = ((p.x ~/ 4) + (p.y ~/ 4)).isEven || flat;
      p
        ..r = stripe ? 40 : 90
        ..g = stripe ? 170 : 210
        ..b = stripe ? 50 : 80;
    }
    return img.encodeJpg(im, quality: 90);
  }
}

class FakeShare implements ShareService {
  String? text;
  int photos = 0;

  @override
  Future<void> share({required String text, List<Uint8List> photos = const [], String? subject}) async {
    this.text = text;
    this.photos = photos.length;
  }
}

/// Backend stand-in: canned answers, can be offline, records feedback.
class FakeHealthService implements HealthService {
  FakeHealthService({this.scenario = MockScenario.single, this.offline = false});

  MockScenario scenario;
  bool offline;
  final feedback = <Map<String, dynamic>>[];
  final unmapped = <String>[];
  int calls = 0;

  @override
  Future<HealthDiagnosis> diagnose(HealthRequest request) async {
    calls++;
    if (offline) throw const HealthOffline();
    return HealthDiagnosis.fromJson(cannedVisionAnswer(scenario, CannedProvider(request.cropId).identify(scenario)));
  }

  @override
  Future<void> sendFeedback(Map<String, dynamic> f) async {
    if (offline) throw const HealthOffline();
    feedback.add(f);
  }

  @override
  Future<void> reportUnmapped(List<String> labels, String cropId) async => unmapped.addAll(labels);
}

final planting = Planting(
  id: 'pl1',
  cropId: 'maize',
  fieldName: 'Top field',
  plantingDate: DateTime(2026, 10, 30),
  emergenceDate: DateTime(2026, 11, 6),
);

Finder navTab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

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
  await tester.tap(f);
  await settle(tester);
}

class Harness {
  Harness({MockScenario scenario = MockScenario.single, bool offline = false})
      : service = FakeHealthService(scenario: scenario, offline: offline);

  final FakeHealthService service;
  final camera = LeafCamera();
  final share = FakeShare();
  final photos = MemoryPhotoStore();
  final notifications = FakeNotifications();
  final online = StreamController<bool>.broadcast();
  late ProviderContainer container;

  Future<void> pump(WidgetTester tester, {String? at, bool withPlanting = true}) async {
    final store = MemoryJsonStore();
    await seedFarm(store);
    if (withPlanting) await GrowthRepository(store).save(GrowthState(plantings: [planting]));
    container = await pumpEasyFarm(
      tester,
      settings: const AppSettings(regionId: 'IIA', onboardingDone: true),
      store: store,
      initialLocation: at,
      notifications: notifications,
      online: online.stream,
      overrides: <Override>[
        healthServiceProvider.overrideWithValue(service),
        photoSourceProvider.overrideWithValue(camera),
        photoStoreProvider.overrideWithValue(photos),
        photoPreparerProvider.overrideWithValue((raw) async => preparePhoto(raw)),
        photoQualityCheckerProvider.overrideWithValue((b) async => checkPhotoQuality(b)),
        shareServiceProvider.overrideWithValue(share),
      ],
    );
    // Not awaited: close() waits for listeners, which go away when the container is disposed.
    addTearDown(() => unawaited(online.close()));
  }

  /// Planting page -> Check my crop -> leaf photo (+ whole plant) -> send.
  Future<void> runCheck(WidgetTester tester, {bool plantPhoto = false}) async {
    await tester.tap(navTab('Scan'));
    await settle(tester);
    await tapKey(tester, 'planting_pl1');
    await tapKey(tester, 'checkMyCropPlanting');
    await tapKey(tester, 'slot_leaf_camera');
    if (plantPhoto) await tapKey(tester, 'slot_plant_camera');
    await tapKey(tester, 'sendHealthCheck');
  }

  HealthScan get scan => container.read(healthProvider).requireValue.single;
}

Future<void> scrollToTop(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
  await settle(tester);
}

String headline(WidgetTester tester) => [
      for (final e in find.descendant(of: find.byKey(const Key('healthHeadline')), matching: find.byType(Text)).evaluate())
        (e.widget as Text).data ?? '',
    ].join(' | ');

void main() {
  setUp(useInMemoryPrefs);

  testWidgets('clear single disease: plain result from the checked guide, no doses, no percentages', (tester) async {
    final h = Harness();
    await h.pump(tester);
    await h.runCheck(tester);

    expect(headline(tester), contains('Your maize shows signs that look like grey leaf spot.'));
    expect(headline(tester), contains('How sure: Likely'));
    expect(find.textContaining('%'), findsNothing, reason: 'confidence is never a bare percentage');
    expect(find.byKey(const Key('demoBanner')), findsOneWidget, reason: 'canned answers are marked as a demo');

    for (final k in ['whatWeSee', 'whyItHappens', 'whatToDoNow', 'sprayAdvice', 'preventNextSeason']) {
      await reveal(tester, find.byKey(Key(k)));
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    // AI text only in "What we see"; the rest is crops.json.
    expect(find.textContaining('Long, narrow grey spots between the veins'), findsOneWidget);
    expect(find.textContaining('Fungus – Cercospora zea-maydis'), findsOneWidget);
    // Active ingredients only; trade names hidden until registration is confirmed.
    expect(find.text('• Propiconazole'), findsOneWidget);
    expect(find.textContaining('Tilt'), findsNothing);
    expect(find.textContaining('Use the rate on the label. Easy Farm never gives doses.'), findsOneWidget);
    await reveal(tester, find.textContaining('Varieties rated tolerant'));
    expect(find.textContaining('SC 513 (T)'), findsOneWidget);
    expect(find.textContaining('SC 403'), findsNothing, reason: 'not on the current list (active: false)');

    await reveal(tester, find.byType(DisclaimerBanner));
    expect(find.text('This is a guide, not a final diagnosis. An expert who sees the field can tell you for sure.'), findsOneWidget);
    expect(find.byKey(const Key('expertCard')), findsOneWidget);
    expect(h.scan.plantingId, 'pl1');
    expect(h.scan.growthStage, contains('Day 14 after the crop came up'));
  });

  testWidgets('ambiguous two-disease case: yes/no questions re-rank the result', (tester) async {
    final h = Harness(scenario: MockScenario.ambiguous);
    await h.pump(tester);
    await h.runCheck(tester);

    expect(headline(tester), contains('may have common rust'));
    expect(find.byKey(const Key('followUps')), findsOneWidget);
    expect(find.text('Are the bumps brick-red and on BOTH sides of the leaf?'), findsOneWidget);
    await tapKey(tester, 'answer_rust_both_sides_no');
    await scrollToTop(tester);

    expect(headline(tester), contains('southern rust'));
    expect(h.scan.followUpAnswers, {'rust_both_sides': false});
    expect(find.byKey(const Key('followUps')), findsNothing, reason: 'clear now');
  });

  testWidgets('non-plant photo: "We couldn\'t see a crop in this photo"', (tester) async {
    final h = Harness(scenario: MockScenario.nonPlant);
    await h.pump(tester);
    await h.runCheck(tester);
    expect(find.text("We couldn't see a crop in this photo"), findsOneWidget);
    expect(find.byKey(const Key('feedbackCard')), findsNothing);
  });

  testWidgets('healthy leaf', (tester) async {
    final h = Harness(scenario: MockScenario.healthy);
    await h.pump(tester);
    await h.runCheck(tester);
    expect(headline(tester), contains('Your maize looks healthy.'));
    expect(find.descendant(of: find.byKey(const Key('healthHeadline')), matching: find.text('Healthy')), findsOneWidget);
  });

  testWidgets('unmapped label: "Possible ...", expert card first, logged for review', (tester) async {
    final h = Harness(scenario: MockScenario.unmapped);
    await h.pump(tester);
    await h.runCheck(tester);

    expect(headline(tester), contains('Possible Maize bushy stunt'));
    // Both near the top of the page: the expert card comes first.
    expect(
      tester.getTopLeft(find.byKey(const Key('expertCard'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('unmapped'), skipOffstage: false)).dy),
    );
    expect(h.service.unmapped, ['Maize bushy stunt']);
    final log = await h.container.read(healthRepositoryProvider).unmappedLog();
    expect(log.single['label'], 'Maize bushy stunt');
  });

  testWidgets('offline: queued with a symptom checker, sent and notified when back online', (tester) async {
    final h = Harness(offline: true);
    await h.pump(tester);
    await h.runCheck(tester);

    expect(find.text('We will check this when you are back online'), findsOneWidget);
    expect(h.scan.state, HealthScanState.queued);
    await tapKey(tester, 'openSymptomChecker');
    await tapKey(tester, 'symptom_leaf_long_grey_lesions');
    await reveal(tester, find.byKey(const Key('match_grey_leaf_spot')));
    expect(find.byKey(const Key('match_grey_leaf_spot')), findsOneWidget);

    h.service.offline = false;
    h.online.add(true);
    await settle(tester);
    expect(h.scan.state, HealthScanState.done);
    expect(h.notifications.shown.single, startsWith('Your crop check is ready'));
  });

  testWidgets('a blurry photo gets a specific tip; it can be retaken or used anyway', (tester) async {
    final h = Harness();
    h.camera.flat = true;
    await h.pump(tester, at: '/scan/health?crop=maize');
    await tapKey(tester, 'slot_leaf_camera');
    expect(find.textContaining('The photo is blurry. Hold the phone still'), findsOneWidget);
    await reveal(tester, find.byKey(const Key('sendHealthCheck')));
    expect(tester.widget<FilledButton>(find.byKey(const Key('sendHealthCheck'))).onPressed, isNull);

    h.camera.flat = false;
    await tapKey(tester, 'slot_leaf_camera');
    expect(find.text('Good photo'), findsOneWidget);
    await reveal(tester, find.byKey(const Key('sendHealthCheck')));
    expect(tester.widget<FilledButton>(find.byKey(const Key('sendHealthCheck'))).onPressed, isNotNull);
  });

  testWidgets('share scan sends a short report with the photos', (tester) async {
    final h = Harness();
    await h.pump(tester);
    await h.runCheck(tester, plantPhoto: true);
    await tapKey(tester, 'shareScan');
    expect(h.share.photos, 2);
    expect(h.share.text, contains('Easy Farm crop check'));
    expect(h.share.text, contains('Top field'));
    expect(h.share.text, contains('grey leaf spot'));
    expect(h.share.text, contains('This is a guide, not a final diagnosis'));
  });

  testWidgets('find an expert: directory with the district note, call buttons and share', (tester) async {
    final h = Harness();
    await h.pump(tester);
    await h.runCheck(tester);
    await tapKey(tester, 'findExpert');
    expect(find.text('AGRITEX officer for Harare'), findsOneWidget);
    await reveal(tester, find.byKey(const Key('shareTo_seed_co')));
    expect(find.byKey(const Key('expert_seed_co')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('expert_seed_co')), matching: find.text('Call')), findsOneWidget);
    await tapKey(tester, 'shareTo_seed_co');
    expect(h.share.text, contains('Easy Farm crop check'));
  });

  testWidgets('"Was this right?" is stored; photos go to the server only with consent', (tester) async {
    final h = Harness();
    await h.pump(tester);
    await h.runCheck(tester);
    await tapKey(tester, 'feedback_expertSaid');
    await tester.enterText(find.byKey(const Key('feedbackExpertText')), 'Northern leaf blight');
    await tapKey(tester, 'sendFeedback');
    expect(find.byKey(const Key('feedbackThanks')), findsOneWidget);
    expect(h.scan.feedback!.expertLabel, 'Northern leaf blight');
    expect(h.scan.feedback!.keepPhotos, isFalse);
    expect(h.service.feedback.single.containsKey('images'), isFalse);
    expect(h.scan.feedbackSent, isTrue);
  });

  testWidgets('consent given: feedback includes the photos', (tester) async {
    final h = Harness();
    await h.pump(tester);
    await h.runCheck(tester);
    await tapKey(tester, 'feedback_right');
    await tapKey(tester, 'feedbackConsent');
    await tapKey(tester, 'sendFeedback');
    expect((h.service.feedback.single['images'] as List).length, 1);
  });

  testWidgets('"Check my crop" runs both: the whole-plant photo opens the Growth check', (tester) async {
    final h = Harness();
    await h.pump(tester);
    await h.runCheck(tester, plantPhoto: true);
    await tapKey(tester, 'measureFromHealth');
    expect(find.byType(MeasureScreen), findsOneWidget);
    expect(find.byKey(const Key('handle_plantTop')), findsOneWidget);
  });

  testWidgets('history: planting page lists its crop checks', (tester) async {
    final h = Harness();
    await h.pump(tester);
    await h.runCheck(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await reveal(tester, find.byKey(Key('healthScan_${h.scan.id}')));
    expect(find.byKey(Key('healthScan_${h.scan.id}')), findsOneWidget);
  });

  group('accessibility: text scale 1.5 does not overflow the result screen', () {
    for (final s in [MockScenario.single, MockScenario.ambiguous, MockScenario.unmapped, MockScenario.nonPlant]) {
      testWidgets(s.name, (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final h = Harness(scenario: s);
        await h.pump(tester);
        await h.runCheck(tester, plantPhoto: true);
        // Scroll to the end so every card is laid out; an overflow fails the test.
        final list = find.byType(Scrollable).first;
        for (var i = 0; i < 12; i++) {
          await tester.drag(list, const Offset(0, -500));
          await settle(tester);
        }
        expect(tester.takeException(), isNull);
      });
    }
  });
}
