import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../growth/growth_providers.dart';
import '../growth/presentation/growth_widgets.dart';

/// Scan tab: Growth check (plantings and their scans) and the Health check (Prompt 6).
class ScanScreen extends ConsumerWidget {
  const ScanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.scanTitle),
        body: AsyncValueView(
          value: ref.watch(growthDepsProvider),
          builder: (context, deps) {
            final plantings = [...deps.growth.plantings]..sort((a, b) => b.plantingDate.compareTo(a.plantingDate));
            return ListView(
              padding: Spacing.screen,
              children: [
                SectionHeader(title: l10n.growthCheckTitle),
                Text(l10n.growthCheckIntro, style: theme.textTheme.bodyMedium),
                const SizedBox(height: Spacing.md),
                if (plantings.isEmpty)
                  InfoCard(icon: Icons.eco_outlined, title: l10n.noPlantingsTitle, body: l10n.noPlantingsBody),
                for (final p in plantings)
                  Card(
                    child: ListTile(
                      key: Key('planting_${p.id}'),
                      minVerticalPadding: Spacing.md,
                      leading: const Icon(Icons.grass_outlined),
                      title: Text(l10n.plantingTitle(deps.cropName(p.cropId), p.fieldName)),
                      subtitle: Text(l10n.plantedOn(longDate.format(p.plantingDate))),
                      trailing: switch (deps.growth.latestFor(p.id)) {
                        final s? => GrowthStatusChip(s.status),
                        null => const Icon(Icons.chevron_right),
                      },
                      onTap: () => context.push(AppRoutes.planting(p.id)),
                    ),
                  ),
                const SizedBox(height: Spacing.md),
                FilledButton.icon(
                  key: const Key('addPlanting'),
                  onPressed: () => context.push(AppRoutes.newPlanting),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addPlanting),
                ),
                SectionHeader(title: l10n.healthCheckTitle),
                InfoCard(
                  icon: Icons.healing_outlined,
                  title: l10n.healthCheckTitle,
                  body: l10n.healthCheckSoonBody,
                  trailing: Text(l10n.comingSoon, style: theme.textTheme.labelMedium),
                  onTap: () => context.push(AppRoutes.healthCheck),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Placeholder until the Health check is built (Prompt 6).
class HealthCheckScreen extends StatelessWidget {
  const HealthCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.healthCheckTitle),
      body: EmptyState(
        icon: Icons.healing_outlined,
        title: l10n.healthCheckSoonTitle,
        message: l10n.healthCheckSoonPage,
      ),
    );
  }
}
