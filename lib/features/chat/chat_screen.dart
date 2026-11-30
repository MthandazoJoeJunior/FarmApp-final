import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';

/// Chat tab. Placeholder for "Ask Easy Farm" (Prompt 7).
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.chatTitle),
        body: EmptyState(
          icon: Icons.forum_outlined,
          title: l10n.chatPlaceholderTitle,
          message: l10n.chatPlaceholderBody,
        ),
      ),
    );
  }
}
