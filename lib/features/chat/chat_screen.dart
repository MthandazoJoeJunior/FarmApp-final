import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/providers.dart';
import '../farm/farm_providers.dart';
import '../growth/growth_providers.dart';
import '../health/domain/health_models.dart';
import '../health/health_providers.dart';
import '../health/presentation/health_widgets.dart' show healthHeadline;
import 'chat_context.dart';
import 'chat_providers.dart';
import 'domain/chat_models.dart';

/// Maps a reply's in-app route onto the Chat tab's own stack, so back from the
/// opened screen returns to the chat. Weather and farm open on top of the tabs.
String chatRoute(String route) {
  final u = Uri.parse(route);
  final p = u.path;
  String withQuery(String path) => u.hasQuery ? '$path?${u.query}' : path;
  if (p == AppRoutes.weather || p.startsWith('${AppRoutes.weather}/') || p == AppRoutes.farm) return route;
  if (p == AppRoutes.varietyFinder) return withQuery('/chat/variety-finder');
  if (p == AppRoutes.soilAndLime) return '/chat/soil-and-lime';
  if (p.startsWith('/crops/variety/')) return '/chat/variety/${p.substring('/crops/variety/'.length)}';
  if (p.startsWith('/crops/')) return '/chat/crops/${p.substring('/crops/'.length)}';
  if (p == AppRoutes.contacts) return withQuery('/chat/contacts');
  if (p == AppRoutes.help) return '/chat/help';
  if (p.startsWith('/scan/health/result/')) return '/chat/health/result/${p.substring('/scan/health/result/'.length)}';
  if (p == '/scan/health') return withQuery('/chat/health');
  return route;
}

/// Chat tab: "Easy Farm Assistant". The tab keeps its scroll position and the
/// typed draft when the farmer switches tabs (the tab stays alive).
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _draft = TextEditingController();
  final _scroll = ScrollController();
  var _atBottom = true;
  var _listening = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (!_scroll.hasClients) return;
      _atBottom = _scroll.position.pixels >= _scroll.position.maxScrollExtent - 80;
    });
    _draft.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd({bool force = false}) {
    if (!force && !_atBottom) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send([String? text]) async {
    final q = (text ?? _draft.text).trim();
    if (q.isEmpty) return;
    _draft.clear();
    _scrollToEnd(force: true);
    await ref.read(chatProvider.notifier).send(q);
  }

  Future<void> _openAction(ChatAction a) async {
    if (a.type == 'url') {
      await openLink(context, Uri.parse(a.route));
      return;
    }
    await context.push(chatRoute(a.route));
  }

  Future<void> _camera() async {
    final l10n = AppLocalizations.of(context);
    // Pre-fill the crop from the farmer's latest planting, as the Scan tab does.
    final plantings = [...?ref.read(growthProvider).value?.plantings]..sort((a, b) => a.plantingDate.compareTo(b.plantingDate));
    final scanId = await context.push<String>(
      plantings.isEmpty ? '/chat/health' : Uri(path: '/chat/health', queryParameters: {'planting': plantings.last.id}).toString(),
    );
    if (scanId == null || !mounted) return;
    // The result needs the scans, crops, label map and look-alike questions loaded.
    await Future.wait([
      ref.read(healthProvider.future),
      ref.read(cropCatalogProvider.future),
      ref.read(diseaseLabelMapProvider.future),
      ref.read(followUpLibraryProvider.future),
    ]);
    if (!mounted) return;
    final view = ref.read(healthAssessmentProvider(scanId)).value;
    if (view == null) return;
    final (scan, crop, a) = view;
    ref.read(chatProvider.notifier).addLocalExchange(
      userText: l10n.chatHealthUser,
      replyText: scan.state == HealthScanState.done ? l10n.chatHealthReply(healthHeadline(l10n, crop, a)) : l10n.chatHealthQueued,
      actions: [ChatAction(type: 'route', route: AppRoutes.healthResult(scanId), label: l10n.chatSeeResult)],
    );
    _scrollToEnd(force: true);
  }

  Future<void> _mic() async {
    final speech = ref.read(speechInputProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    if (_listening) {
      await speech.stop();
      setState(() => _listening = false);
      return;
    }
    final ok = await speech.start(onResult: (words, done) {
      if (!mounted) return;
      _draft.text = words;
      _draft.selection = TextSelection.collapsed(offset: words.length);
      if (done) setState(() => _listening = false);
    });
    if (!mounted) return;
    if (ok) {
      setState(() => _listening = true);
    } else {
      messenger.showSnackBar(SnackBar(content: Text(l10n.chatMicUnavailable)));
    }
  }

  Future<void> _confirmClear() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.chatClearTitle),
        content: Text(l10n.chatClearBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(key: const Key('confirmClear'), onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.chatClear)),
        ],
      ),
    );
    if (ok == true) await ref.read(chatProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(chatProvider);
    final attached = ref.watch(chatContextProvider);
    final voice = ref.watch(appSettingsProvider.select((s) => s.voiceInput));
    final messages = history.value ?? const <ChatMessage>[];
    final busy = messages.any((m) => m.status == MessageStatus.streaming);

    // Follow the reply as it streams in, unless the farmer scrolled up.
    ref.listen(chatProvider, (_, _) => _scrollToEnd());

    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(
          title: l10n.chatTitle,
          actions: [
            PopupMenuButton<String>(
              key: const Key('chatMenu'),
              tooltip: l10n.chatMenu,
              onSelected: (v) => v == 'clear' ? _confirmClear() : null,
              itemBuilder: (context) => [
                PopupMenuItem(value: 'clear', enabled: messages.isNotEmpty, child: Text(l10n.chatClear)),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            if (attached != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.sm, Spacing.lg, 0),
                child: InfoCard(
                  key: const Key('chatContextCard'),
                  icon: Icons.insights_outlined,
                  title: attached.title,
                  body: attached.summary,
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: l10n.cancel,
                    onPressed: () => ref.read(chatContextProvider.notifier).set(null),
                  ),
                ),
              ),
            Expanded(
              child: history.isLoading
                  ? const LoadingSkeleton()
                  : messages.isEmpty
                      ? _Suggestions(onPick: _send)
                      : ListView.builder(
                          key: const PageStorageKey('chatMessages'),
                          controller: _scroll,
                          padding: const EdgeInsets.all(Spacing.lg),
                          itemCount: messages.length,
                          itemBuilder: (context, i) => _Bubble(
                            key: ValueKey(messages[i].id),
                            message: messages[i],
                            onAction: _openAction,
                          ),
                        ),
            ),
            _InputBar(
              controller: _draft,
              busy: busy,
              voice: voice,
              listening: _listening,
              onSend: () => _send(),
              onCamera: _camera,
              onMic: _mic,
            ),
          ],
        ),
      ),
    );
  }
}

class _Suggestions extends ConsumerWidget {
  const _Suggestions({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Use the farmer's own crop when there is one.
    final plantings = ref.watch(growthProvider).value?.plantings ?? const [];
    final farmCrops = ref.watch(activeFarmProvider).value?.crops.keys ?? const <String>[];
    final cropId = plantings.isNotEmpty ? plantings.last.cropId : (farmCrops.isNotEmpty ? farmCrops.first : 'maize');
    final crop = (ref.watch(cropCatalogProvider).value?.byId(cropId)?.name ?? 'maize').toLowerCase();
    final questions = [
      l10n.chatSuggestPlant(crop),
      l10n.chatSuggestSeed(crop),
      l10n.chatSuggestFaw,
      l10n.chatSuggestTopdress(crop),
    ];
    return ListView(
      padding: const EdgeInsets.all(Spacing.xl),
      children: [
        Icon(Icons.forum_outlined, size: 56, color: theme.colorScheme.primary),
        const SizedBox(height: Spacing.md),
        Text(l10n.chatEmptyTitle, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Spacing.sm),
        Text(l10n.chatEmptyBody, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: Spacing.xl),
        for (final (i, q) in questions.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.sm),
            child: OutlinedButton(
              key: Key('suggestion_$i'),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
              ),
              onPressed: () => onPick(q),
              child: Text(q),
            ),
          ),
      ],
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.busy,
    required this.voice,
    required this.listening,
    required this.onSend,
    required this.onCamera,
    required this.onMic,
  });

  final TextEditingController controller;
  final bool busy;
  final bool voice;
  final bool listening;
  final VoidCallback onSend;
  final VoidCallback onCamera;
  final VoidCallback onMic;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.sm, Spacing.sm, Spacing.sm, Spacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(key: const Key('chatCamera'), tooltip: l10n.chatCamera, onPressed: onCamera, icon: const Icon(Icons.photo_camera_outlined)),
              if (voice)
                IconButton(
                  key: const Key('chatMic'),
                  tooltip: listening ? l10n.chatListening : l10n.chatMic,
                  onPressed: onMic,
                  icon: Icon(listening ? Icons.mic : Icons.mic_none, color: listening ? theme.colorScheme.error : null),
                ),
              Expanded(
                child: TextField(
                  key: const Key('chatInput'),
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => onSend(),
                  decoration: InputDecoration(hintText: listening ? l10n.chatListening : l10n.chatInputHint),
                ),
              ),
              const SizedBox(width: Spacing.xs),
              IconButton.filled(
                key: const Key('chatSend'),
                tooltip: l10n.chatSend,
                onPressed: busy || controller.text.trim().isEmpty ? null : onSend,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble({super.key, required this.message, required this.onAction});

  final ChatMessage message;
  final ValueChanged<ChatAction> onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m = message;
    final user = m.isUser;
    final time = DateFormat.Hm().format(m.at);
    final district = ref.watch(activeFarmProvider).value?.district;

    Widget body;
    switch (m.status) {
      case MessageStatus.streaming when m.text.isEmpty:
        body = Semantics(label: l10n.chatTyping, child: const _TypingDots(key: Key('typingIndicator')));
      case MessageStatus.offline:
        body = _OfflineAnswer(results: m.localResults, onOpen: onAction);
      case MessageStatus.error:
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.text.isNotEmpty) Text(m.text),
            Text(l10n.chatError, style: TextStyle(color: scheme.error)),
            TextButton.icon(
              onPressed: () => ref.read(chatProvider.notifier).retry(m.id),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        );
      default:
        body = Text(m.text, key: Key('text_${m.id}'), style: theme.textTheme.bodyLarge?.copyWith(color: user ? scheme.onPrimaryContainer : null));
    }

    final bubble = GestureDetector(
      onLongPress: m.text.isEmpty
          ? null
          : () {
              Clipboard.setData(ClipboardData(text: m.text));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.chatCopied)));
            },
      child: Container(
        key: Key('bubble_${m.id}'),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.85),
        padding: const EdgeInsets.all(Spacing.md),
        decoration: BoxDecoration(
          color: user ? scheme.primaryContainer : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(user ? 16 : 4),
            bottomRight: Radius.circular(user ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.demo)
              Padding(
                padding: const EdgeInsets.only(bottom: Spacing.xs),
                child: Text(l10n.chatDemo, key: const Key('chatDemo'), style: theme.textTheme.labelSmall?.copyWith(color: scheme.error)),
              ),
            body,
          ],
        ),
      ),
    );

    final done = !user && m.status == MessageStatus.done;
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.md),
      child: Column(
        crossAxisAlignment: user ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          bubble,
          if (done && m.actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.xs,
                children: [
                  for (final a in m.actions)
                    ActionChip(
                      key: Key('action_${a.route}'),
                      avatar: Icon(a.type == 'url' ? Icons.open_in_new : Icons.arrow_forward, size: 18),
                      label: Text(a.label),
                      onPressed: () => onAction(a),
                    ),
                ],
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(time, style: theme.textTheme.labelSmall),
              if (done) ...[
                const SizedBox(width: Spacing.xs),
                IconButton(
                  key: Key('up_${m.id}'),
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.chatHelpful,
                  isSelected: m.rating == 1,
                  onPressed: () => ref.read(chatProvider.notifier).rate(m.id, 1),
                  icon: const Icon(Icons.thumb_up_outlined, size: 18),
                  selectedIcon: const Icon(Icons.thumb_up, size: 18),
                ),
                IconButton(
                  key: Key('down_${m.id}'),
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.chatNotHelpful,
                  isSelected: m.rating == -1,
                  onPressed: () => ref.read(chatProvider.notifier).rate(m.id, -1),
                  icon: const Icon(Icons.thumb_down_outlined, size: 18),
                  selectedIcon: const Icon(Icons.thumb_down, size: 18),
                ),
              ],
            ],
          ),
          if (done)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.chatGuidance, style: theme.textTheme.labelSmall),
                TextButton(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: () => context.push(chatRoute(AppRoutes.contactsFor(district))),
                  child: Text(l10n.talkToExpert),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _OfflineAnswer extends StatelessWidget {
  const _OfflineAnswer({required this.results, required this.onOpen});

  final List<LocalResult> results;
  final ValueChanged<ChatAction> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      key: const Key('offlineAnswer'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Icon(Icons.cloud_off_outlined, size: 18),
          const SizedBox(width: Spacing.xs),
          Text(l10n.chatOfflineTitle, style: theme.textTheme.titleSmall),
        ]),
        const SizedBox(height: Spacing.xs),
        Text(results.isEmpty ? l10n.chatOfflineNone : l10n.chatOfflineBody),
        for (final (i, r) in results.indexed)
          Card(
            key: Key('localResult_$i'),
            margin: const EdgeInsets.only(top: Spacing.sm),
            child: ExpansionTile(
              key: Key('local_${r.kind}_$i'),
              leading: Icon(switch (r.kind) {
                'faq' => Icons.help_outline,
                'problem' => Icons.healing_outlined,
                _ => Icons.menu_book_outlined,
              }),
              title: Text(r.title, style: theme.textTheme.titleSmall),
              childrenPadding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.md),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.text),
                if (r.source != null) ...[
                  const SizedBox(height: Spacing.xs),
                  Text(l10n.causeSources(r.source!), style: theme.textTheme.bodySmall),
                ],
                if (r.route != null)
                  TextButton.icon(
                    onPressed: () => onOpen(ChatAction(type: 'route', route: r.route!, label: r.title)),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(l10n.chatOpen),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Three dots that pulse while the reply is on its way.
class _TypingDots extends StatefulWidget {
  const _TypingDots({super.key});

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox(
      height: 20,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Opacity(
                  opacity: 0.3 + 0.7 * (((_c.value * 3 - i) % 3) < 1 ? 1 : 0),
                  child: CircleAvatar(radius: 4, backgroundColor: color),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
