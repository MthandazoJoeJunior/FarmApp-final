import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';

/// Scan tab. Placeholder for the growth check and health check (Prompts 5 and 6).
class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.scanTitle),
        body: EmptyState(
          icon: Icons.center_focus_strong_outlined,
          title: l10n.scanPlaceholderTitle,
          message: l10n.scanPlaceholderBody,
        ),
      ),
    );
  }
}
