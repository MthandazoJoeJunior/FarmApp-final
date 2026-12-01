import 'dart:async';

import 'package:easy_farm/core/settings/app_settings.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/features/chat/chat_providers.dart';
import 'package:easy_farm/features/chat/chat_screen.dart';
import 'package:easy_farm/features/chat/data/speech_input.dart';
import 'package:easy_farm/features/chat/domain/chat_models.dart';
import 'package:easy_farm/features/crop_guides/crop_guide_screen.dart';
import 'package:easy_farm/features/growth/data/growth_repository.dart';
import 'package:easy_farm/features/growth/data/photo_service.dart';
import 'package:easy_farm/features/growth/growth_providers.dart';
import 'package:easy_farm/features/health/domain/photo_quality.dart';
import 'package:easy_farm/features/health/health_providers.dart';
import 'package:easy_farm/features/health/presentation/health_capture_screen.dart';
import 'package:easy_farm/features/health/presentation/health_result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../health/health_ui_test.dart' show FakeHealthService, FakeShare, LeafCamera, planting;

class FakeSpeech implements SpeechInput {
  @override
  Future<bool> start({required void Function(String words, bool done) onResult}) async {
    onResult('when should I top', false);
    onResult('when should I top-dress maize', true);
    return true;
  }

  @override
  Future<void> stop() async {}
}

Finder navTab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> openChat(WidgetTester tester) async {
  await tester.tap(navTab('Chat'));
  await settle(tester);
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('chatInput')), text);
  await tester.pump();
}

Future<ProviderContainer> pump(
  WidgetTester tester, {
  JsonStore? store,
  Stream<bool>? online,
  bool voice = false,
  List<Override> overrides = const [],
}) async {
  final s = store ?? MemoryJsonStore();
  await seedFarm(s);
  return pumpEasyFarm(
    tester,
    settings: AppSettings(regionId: 'IIA', onboardingDone: true, voiceInput: voice),
    store: s,
    online: online,
    overrides: [speechInputProvider.overrideWithValue(FakeSpeech()), ...overrides],
  );
}

Future<void> scrollChatToTop(WidgetTester tester) async {
  await tester.drag(find.byKey(const PageStorageKey('chatMessages')), const Offset(0, 3000));
  await settle(tester);
}

List<ChatMessage> history(ProviderContainer c) => c.read(chatProvider).requireValue;

/// Pumps until the reply has finished streaming (settle() stops during the
/// pauses between stream events).
Future<void> waitForReply(WidgetTester tester, ProviderContainer c) async {
  for (var i = 0; i < 200; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    final h = c.read(chatProvider).value ?? const <ChatMessage>[];
    if (h.isNotEmpty && !h.any((m) => m.status == MessageStatus.streaming)) break;
  }
  await settle(tester);
}

void main() {
  setUp(useInMemoryPrefs);

  testWidgets('the chat tab is "Easy Farm Assistant" with 4 suggested questions', (tester) async {
    await pump(tester);
    await openChat(tester);
    expect(find.widgetWithText(AppBar, 'Easy Farm Assistant'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('suggestion_$i')), findsOneWidget);
    }
    expect(find.text('Is it time to plant maize in my area?'), findsOneWidget);
    expect(find.text('How do I control fall armyworm?'), findsOneWidget);
  });

  testWidgets('sending a message shows the reply streaming in from the mock', (tester) async {
    final c = await pump(tester);
    await openChat(tester);
    await type(tester, 'When do I put gypsum on groundnuts?');
    await tester.tap(find.byKey(const Key('chatSend')));
    await tester.pump(const Duration(milliseconds: 10));

    // First the typing indicator, then part of the text, then all of it.
    expect(find.byKey(const Key('typingIndicator')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    final reply = history(c).last;
    expect(reply.status, MessageStatus.streaming);
    expect(reply.text, isNotEmpty);
    expect(reply.text, isNot(contains('shells stay empty')));

    await waitForReply(tester, c);
    final done = history(c).last;
    expect(done.status, MessageStatus.done);
    expect(find.textContaining('Put gypsum on at flowering, 7–8 weeks after planting'), findsOneWidget);
    expect(find.textContaining('Source: Seed Co Farmers Guide – Grain Crops, p. 41'), findsOneWidget);
    expect(find.byKey(const Key('chatDemo')), findsOneWidget, reason: 'mock answers say they are a demo');
    expect(find.text('Guidance, not a guarantee.'), findsOneWidget);
    expect(find.byKey(const Key('action_/crops/groundnuts')), findsOneWidget);
    expect(find.text('Open groundnut guide'), findsOneWidget);
    // The question is just above the reply (built, but scrolled off the top).
    expect(find.text('When do I put gypsum on groundnuts?', skipOffstage: false), findsOneWidget);
  });

  testWidgets('an action chip opens the guide; back returns to the chat with history intact', (tester) async {
    final c = await pump(tester);
    await openChat(tester);
    await type(tester, 'How do I inoculate soya seed?');
    await tester.tap(find.byKey(const Key('chatSend')));
    await waitForReply(tester, c);

    await tester.tap(find.byKey(const Key('action_/crops/soyabeans')));
    await settle(tester);
    expect(find.byType(CropGuideScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.forum)), findsNothing,
        reason: 'sanity: nav bar is still there');

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(history(c), hasLength(2));
    await scrollChatToTop(tester);
    expect(find.text('How do I inoculate soya seed?'), findsOneWidget);
    expect(find.textContaining('100 g of inoculant'), findsOneWidget);

    // System back too.
    await tester.ensureVisible(find.byKey(const Key('action_/crops/soyabeans')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('action_/crops/soyabeans')));
    await settle(tester);
    await systemBack(tester);
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('offline: "You\'re offline" and matching FAQ cards from the phone', (tester) async {
    final c = await pump(tester, online: Stream.value(false));
    await openChat(tester);
    await type(tester, 'How do I inoculate soya seed?');
    await tester.tap(find.byKey(const Key('chatSend')));
    await settle(tester);

    expect(find.text("You're offline"), findsOneWidget);
    expect(history(c).last.status, MessageStatus.offline);
    final first = find.byKey(const Key('local_faq_0'));
    expect(first, findsOneWidget);
    expect(find.descendant(of: first, matching: find.text('How do I inoculate soya seed?')), findsOneWidget);
    await tester.tap(first);
    await settle(tester);
    expect(find.textContaining('Mix 100 g of inoculant with 1 litre of clean water'), findsOneWidget);
    expect(find.textContaining('Seed Co Farmers Guide – Grain Crops, page 35'), findsOneWidget);
  });

  testWidgets('the chat keeps its scroll position and draft when switching tabs', (tester) async {
    final store = MemoryJsonStore();
    await store.write(ChatController.storeKey, [
      for (var i = 0; i < 30; i++)
        ChatMessage(id: 'm$i', role: i.isEven ? ChatRole.user : ChatRole.assistant, text: 'Message number $i', at: fixtureNow)
            .toJson(),
    ]);
    await pump(tester, store: store);
    await openChat(tester);
    final list = find.byKey(const PageStorageKey('chatMessages'));
    await tester.drag(list, const Offset(0, 600));
    await settle(tester);
    ScrollPosition position() => tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable))).position;
    final before = position().pixels;
    expect(before, lessThan(position().maxScrollExtent));
    await type(tester, 'half typed question');

    await tester.tap(navTab('Home'));
    await settle(tester);
    await tester.tap(navTab('Crops'));
    await settle(tester);
    await openChat(tester);

    expect(position().pixels, before);
    expect(find.text('half typed question'), findsOneWidget);
  });

  testWidgets('a suggestion sends straight away', (tester) async {
    final c = await pump(tester);
    await openChat(tester);
    await tester.tap(find.byKey(const Key('suggestion_2')));
    await waitForReply(tester, c);
    expect(history(c).first.text, 'How do I control fall armyworm?');
    expect(find.text('Open Health check'), findsOneWidget);
  });

  testWidgets('thumbs up is stored; long-press copies; "Clear chat" empties it', (tester) async {
    final c = await pump(tester);
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await openChat(tester);
    await type(tester, 'When must I stop irrigating wheat?');
    await tester.tap(find.byKey(const Key('chatSend')));
    await waitForReply(tester, c);
    final reply = history(c).last;

    await tester.tap(find.byKey(Key('up_${reply.id}')));
    await settle(tester);
    expect(history(c).last.rating, 1);

    await tester.longPress(find.byKey(Key('bubble_${reply.id}')));
    await settle(tester);
    expect(clipboard, contains('peduncle'));
    expect(find.text('Copied'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chatMenu')));
    await settle(tester);
    await tester.tap(find.text('Clear chat').last);
    await settle(tester);
    await tester.tap(find.byKey(const Key('confirmClear')));
    await settle(tester);
    expect(history(c), isEmpty);
    expect(find.byKey(const Key('suggestion_0')), findsOneWidget);
  });

  testWidgets('history is saved on the phone', (tester) async {
    final store = MemoryJsonStore();
    final c = await pump(tester, store: store);
    await openChat(tester);
    await type(tester, 'When should I top-dress maize?');
    await tester.tap(find.byKey(const Key('chatSend')));
    await waitForReply(tester, c);
    final saved = await store.read(ChatController.storeKey) as List;
    expect(saved, hasLength(2));
    expect((saved.last as Map)['status'], 'done');
  });

  testWidgets('microphone only when voice typing is on; speech fills the draft', (tester) async {
    await pump(tester);
    await openChat(tester);
    expect(find.byKey(const Key('chatMic')), findsNothing);
  });

  testWidgets('voice typing on: the microphone fills the text field', (tester) async {
    await pump(tester, voice: true);
    await openChat(tester);
    await tester.tap(find.byKey(const Key('chatMic')));
    await settle(tester);
    expect(find.text('when should I top-dress maize'), findsOneWidget);
  });

  testWidgets('camera button runs a Health check and puts the result into the chat', (tester) async {
    final store = MemoryJsonStore();
    await GrowthRepository(store).save(GrowthState(plantings: [planting]));
    final c = await pump(tester, store: store, overrides: [
      healthServiceProvider.overrideWithValue(FakeHealthService()),
      photoSourceProvider.overrideWithValue(LeafCamera()),
      photoStoreProvider.overrideWithValue(MemoryPhotoStore()),
      photoPreparerProvider.overrideWithValue((raw) async => preparePhoto(raw)),
      photoQualityCheckerProvider.overrideWithValue((b) async => checkPhotoQuality(b)),
      shareServiceProvider.overrideWithValue(FakeShare()),
    ]);
    await openChat(tester);
    await tester.tap(find.byKey(const Key('chatCamera')));
    await settle(tester);
    expect(find.byType(HealthCaptureScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('slot_leaf_camera')));
    await settle(tester);
    final send = find.byKey(const Key('sendHealthCheck'));
    await tester.scrollUntilVisible(send, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(send);
    await settle(tester);

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(history(c).first.text, 'I sent crop check photos.');
    expect(history(c).last.text, contains('grey leaf spot'));
    await tester.tap(find.text('See the full result'));
    await settle(tester);
    expect(find.byType(HealthResultScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.byType(ChatScreen), findsOneWidget);
    await scrollChatToTop(tester);
    expect(find.text('I sent crop check photos.'), findsOneWidget);
  });

  testWidgets('the farm context goes with the question (region, district, plantings, no personal details)',
      (tester) async {
    final store = MemoryJsonStore();
    await GrowthRepository(store).save(GrowthState(plantings: [planting]));
    final c = await pump(tester, store: store);
    c.listen(chatRequestContextProvider, (_, _) {});
    await c.read(growthProvider.future);
    await settle(tester);
    final ctx = c.read(chatRequestContextProvider);
    expect(ctx['region'], 'IIA');
    expect(ctx['region_name'], 'Region 2A');
    expect(ctx['district'], 'Harare');
    expect((ctx['plantings'] as List).single, containsPair('crop', 'maize'));
    expect(ctx['language'], 'en');
    expect(ctx.keys, isNot(contains('lat')));
    expect(ctx.toString(), isNot(contains('-17.8')), reason: 'no exact farm position');
  });
}
