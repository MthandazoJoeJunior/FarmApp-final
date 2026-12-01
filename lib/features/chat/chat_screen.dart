import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import 'chat_context.dart';

/// Chat tab. Placeholder for "Ask Easy Farm" (Prompt 7). Shows what the
/// farmer came from (e.g. a growth check) so the chat can use it as context.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final chatContext = ref.watch(chatContextProvider);
    final empty = EmptyState(
      icon: Icons.forum_outlined,
      title: l10n.chatPlaceholderTitle,
      message: l10n.chatPlaceholderBody,
    );
    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.chatTitle),
        body: chatContext == null
            ? empty
            : ListView(
                padding: Spacing.screen,
                children: [
                  InfoCard(
                    key: const Key('chatContextCard'),
                    icon: Icons.insights_outlined,
                    title: chatContext.title,
                    body: chatContext.summary,
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: l10n.cancel,
                      onPressed: () => ref.read(chatContextProvider.notifier).set(null),
                    ),
                  ),
                  empty,
                ],
              ),
      ),
    );
  }
}
