import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/device_auth.dart';
import '../../core/settings/app_settings.dart';
import '../../core/storage/json_store.dart';
import '../../data/providers.dart';
import '../crop_guides/planting_status.dart';
import '../farm/farm_providers.dart';
import '../growth/domain/growth_models.dart';
import '../growth/growth_providers.dart';
import '../health/health_providers.dart';
import '../support/support_providers.dart';
import '../weather/weather_providers.dart';
import 'chat_context.dart';
import '../weather/domain/advice.dart';
import 'data/chat_service.dart';
import 'data/speech_input.dart';
import 'domain/chat_models.dart';
import 'domain/local_search.dart';

final chatServiceProvider = Provider<ChatService>((ref) => ApiChatService(ref.watch(apiClientProvider)));

final speechInputProvider = Provider<SpeechInput>((ref) => DeviceSpeechInput());

/// FAQ + crop guides + disease library, for the offline answer.
final localSearchProvider = FutureProvider<LocalSearch>((ref) async {
  final faq = await ref.watch(faqProvider.future);
  final crops = await ref.watch(cropCatalogProvider.future);
  final regions = await ref.watch(regionCatalogProvider.future);
  final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
  final guideKey = regionId == null ? null : regions.byId(regionId)?.guideKey;
  return LocalSearch.build(faq: faq, crops: crops, guideKey: guideKey);
});

String? _plantingWord(PlantingView kind) => switch (kind) {
      PlantingView.plantNow => 'Plant now',
      PlantingView.wait => 'Wait: not enough rain yet',
      PlantingView.late => 'Late for planting',
      PlantingView.plantingTime => 'Usual planting time (no farm weather yet)',
      PlantingView.soon => 'Planting starts soon',
      PlantingView.notNow => 'Not planting time',
      PlantingView.unknown => null,
    };

String _day(DateTime d) => d.toIso8601String().substring(0, 10);

/// What the assistant knows about the farmer (sent with every question).
/// No name, phone or exact location: district and region only.
final chatRequestContextProvider = Provider<Map<String, Object?>>((ref) {
  final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
  final region = regionId == null ? null : ref.watch(regionCatalogProvider).value?.byId(regionId);
  final farm = ref.watch(activeFarmProvider).value;
  final deps = ref.watch(growthDepsProvider).value;
  final advice = ref.watch(adviceProvider).value;
  final health = ref.watch(healthProvider).value ?? const [];
  final attached = ref.watch(chatContextProvider);

  final cropIds = {
    ...?deps?.growth.plantings.map((p) => p.cropId),
    ...?farm?.crops.keys,
    'maize',
  };
  final status = {
    for (final c in cropIds)
      c: ?_plantingWord(ref.watch(cropPlantingViewProvider(c)).kind),
  };

  GrowthScan? latestGrowth;
  for (final s in deps?.growth.scans ?? const <GrowthScan>[]) {
    if (latestGrowth == null || s.date.isAfter(latestGrowth.date)) latestGrowth = s;
  }
  final latestHealth = ([...health]..sort((a, b) => b.date.compareTo(a.date))).firstOrNull;
  final healthView = latestHealth == null ? null : ref.watch(healthAssessmentProvider(latestHealth.id)).value;

  return {
    'region': regionId,
    'region_name': region == null ? null : 'Region ${region.code}',
    'district': farm?.district,
    'water_source': farm == null ? null : (farm.irrigated ? 'irrigated' : 'dryland'),
    'plantings': [
      for (final p in deps?.growth.plantings ?? const <Planting>[])
        {
          'crop': p.cropId,
          'variety': deps!.varietyName(p),
          'planted': _day(p.plantingDate),
          'emerged': p.emergenceDate == null ? null : _day(p.emergenceDate!),
          'irrigated': p.irrigated,
        },
    ],
    'planting_status': status,
    'weather_summary': ref.watch(weatherSummaryProvider),
    'advice': [
      for (final a in advice?.advice.take(5) ?? const <Advice>[]) {'id': a.id, 'title': a.title},
    ],
    'latest_scan': {
      if (latestGrowth != null)
        'growth': {'date': _day(latestGrowth.date), 'status': latestGrowth.status.name, 'avg_cm': latestGrowth.averageCm.round()},
      if (healthView case (final scan, _, final a))
        'health': {
          'date': _day(scan.date),
          'crop': scan.cropId,
          'level': a.level.name,
          'top': a.top?.disease?.id ?? a.top?.issue.label,
        },
    },
    'attached': attached == null ? null : {'title': attached.title, 'summary': attached.summary, 'scan_id': attached.scanId},
    'language': 'en',
  };
});

final _rand = math.Random();
String _id(DateTime t) => 'm_${t.microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 16).toRadixString(36)}';

final chatProvider = AsyncNotifierProvider<ChatController, List<ChatMessage>>(ChatController.new);

class ChatController extends AsyncNotifier<List<ChatMessage>> {
  static const storeKey = 'chat_history_v1';
  JsonStore get _store => ref.read(jsonStoreProvider);
  StreamSubscription<ChatEvent>? _sub;

  @override
  Future<List<ChatMessage>> build() async {
    ref.onDispose(() => _sub?.cancel());
    final raw = await _store.read(storeKey);
    return [
      if (raw is List)
        for (final m in raw) ChatMessage.fromJson((m as Map).cast<String, dynamic>()),
    ];
  }

  List<ChatMessage> get _list => state.value ?? const [];

  bool get busy => _list.any((m) => m.status == MessageStatus.streaming);

  void _set(List<ChatMessage> list, {bool save = false}) {
    state = AsyncData(list);
    if (save) unawaited(_store.write(storeKey, [for (final m in trimHistory(list)) m.toJson()]));
  }

  void _update(String id, ChatMessage Function(ChatMessage) f, {bool save = false}) =>
      _set([for (final m in _list) m.id == id ? f(m) : m], save: save);

  /// Adds the question and streams the reply. Offline: answers from the phone.
  Future<void> send(String text) async {
    final q = text.trim();
    if (q.isEmpty || busy) return;
    await future;
    final now = ref.read(clockProvider)();
    final user = ChatMessage(id: _id(now), role: ChatRole.user, text: q, at: now);
    final reply = ChatMessage(id: _id(now.add(const Duration(microseconds: 1))), role: ChatRole.assistant, text: '', at: now, status: MessageStatus.streaming);
    _set([..._list, user, reply], save: true);

    if (ref.read(onlineProvider).value == false) {
      await _offline(reply.id, q);
      return;
    }
    final request = ChatRequest(
      messages: messagesForServer([..._list.where((m) => m.id != reply.id)]),
      context: ref.read(chatRequestContextProvider),
    );
    final done = Completer<void>();
    _sub = ref.read(chatServiceProvider).send(request).listen(
      (e) => switch (e) {
        TokenEvent(:final text) => _update(reply.id, (m) => m.copyWith(text: m.text + text)),
        FinalEvent(:final actions, :final sources, :final demo) =>
          _update(reply.id, (m) => m.copyWith(status: MessageStatus.done, actions: actions, sources: sources, demo: demo), save: true),
      },
      onError: (Object e) async {
        if (e is ChatOffline) {
          await _offline(reply.id, q);
        } else {
          // e.g. "Daily limit reached. Try again tomorrow." from the server.
          final reason = e is ChatFailed && e.cause is ApiError ? (e.cause! as ApiError).message : null;
          _update(reply.id, (m) => m.copyWith(status: MessageStatus.error, text: reason ?? m.text), save: true);
        }
        if (!done.isCompleted) done.complete();
      },
      onDone: () {
        _update(reply.id, (m) => m.status == MessageStatus.streaming ? m.copyWith(status: MessageStatus.done) : m, save: true);
        if (!done.isCompleted) done.complete();
      },
      cancelOnError: true,
    );
    await done.future;
  }

  Future<void> _offline(String replyId, String question) async {
    final search = await ref.read(localSearchProvider.future);
    _update(replyId, (m) => m.copyWith(status: MessageStatus.offline, localResults: search.search(question)), save: true);
  }

  /// Asks the same question again (after an error or offline).
  Future<void> retry(String replyId) async {
    final i = _list.indexWhere((m) => m.id == replyId);
    if (i <= 0) return;
    final question = _list[i - 1];
    _set([..._list]..removeRange(i - 1, i + 1), save: true);
    await send(question.text);
  }

  Future<void> rate(String id, int rating) async {
    final m = _list.firstWhere((m) => m.id == id);
    final next = m.rating == rating ? null : rating;
    _update(id, (m) => m.copyWith(rating: next, clearRating: next == null), save: true);
    if (next == null) return;
    try {
      await ref.read(chatServiceProvider).rate(messageId: id, rating: next, text: m.text);
    } catch (_) {
      await ref.read(outboxProvider).add('POST', chatFeedbackPath, body: {'message_id': id, 'rating': next});
    }
  }

  /// Puts a Health check result into the conversation.
  void addLocalExchange({required String userText, required String replyText, List<ChatAction> actions = const []}) {
    final now = ref.read(clockProvider)();
    _set([
      ..._list,
      ChatMessage(id: _id(now), role: ChatRole.user, text: userText, at: now),
      ChatMessage(id: _id(now.add(const Duration(microseconds: 1))), role: ChatRole.assistant, text: replyText, at: now, actions: actions),
    ], save: true);
  }

  Future<void> clear() async {
    final sub = _sub;
    _sub = null;
    _set(const [], save: true);
    // Not awaited: cancelling a finished stream may never complete.
    unawaited(sub?.cancel());
  }
}
