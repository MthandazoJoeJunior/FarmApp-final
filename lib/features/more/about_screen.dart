import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sources = ref.watch(cropCatalogProvider).value?.sources ?? const <String, String>{};
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.aboutTitle),
      body: ListView(
        padding: Spacing.screen,
        children: [
          const Center(child: BrandMark(size: 96)),
          const SizedBox(height: Spacing.lg),
          Center(child: Text(l10n.appTitle, style: theme.textTheme.headlineMedium)),
          const SizedBox(height: Spacing.lg),
          Text(l10n.aboutBody, style: theme.textTheme.bodyLarge),
          SectionHeader(title: l10n.aboutSources),
          InfoCard(
            body: l10n.aboutSourcesBody,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final title in sources.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Spacing.xs),
                    child: Text('• $title', style: theme.textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.lg),
          Card(
            child: ListTile(
              key: const Key('aboutPrivacy'),
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l10n.privacyTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.privacy),
            ),
          ),
          const SizedBox(height: Spacing.md),
          DisclaimerBanner(onTalkToExpert: () => context.push(AppRoutes.contacts)),
          const SizedBox(height: Spacing.lg),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(context: context, applicationName: l10n.appTitle),
            icon: const Icon(Icons.description_outlined),
            label: Text(l10n.aboutLicences),
          ),
        ],
      ),
    );
  }
}
