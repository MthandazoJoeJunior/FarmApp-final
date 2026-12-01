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
import '../health/domain/health_models.dart';
import '../health/health_providers.dart';
import '../health/presentation/health_widgets.dart';

/// Scan tab: Growth check (plantings and their scans) and Health check.
class ScanScreen extends ConsumerWidget {
  const ScanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final health = ref.watch(healthProvider).value ?? const <HealthScan>[];
    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.scanTitle),
        body: AsyncValueView(
          value: ref.watch(growthDepsProvider),
          builder: (context, deps) {
            final plantings = [...deps.growth.plantings]..sort((a, b) => b.plantingDate.compareTo(a.plantingDate));
            final recent = [...health]..sort((a, b) => b.date.compareTo(a.date));
            final queued = health.where((s) => s.state == HealthScanState.queued).length;
            return ListView(
              padding: Spacing.screen,
              children: [
                SectionHeader(title: l10n.healthCheckTitle),
                Text(l10n.healthIntro, style: theme.textTheme.bodyMedium),
                const SizedBox(height: Spacing.md),
                FilledButton.icon(
                  key: const Key('checkMyCrop'),
                  onPressed: () => context.push(AppRoutes.healthCheck()),
                  icon: const Icon(Icons.healing_outlined),
                  label: Text(l10n.checkMyCropButton),
                ),
                const SizedBox(height: Spacing.sm),
                OutlinedButton.icon(
                  key: const Key('symptomChecker'),
                  onPressed: () => context.push(AppRoutes.symptomChecker(null)),
                  icon: const Icon(Icons.checklist),
                  label: Text(l10n.symptomCheckerButton),
                ),
                if (queued > 0) ...[
                  const SizedBox(height: Spacing.md),
                  InfoCard(key: const Key('queuedNotice'), icon: Icons.cloud_off_outlined, body: l10n.healthQueuedCount(queued)),
                ],
                if (recent.isNotEmpty) ...[
                  SectionHeader(title: l10n.healthRecent),
                  for (final s in recent.take(5))
                    HealthScanTile(
                      scan: s,
                      cropName: deps.cropName(s.cropId),
                      onTap: () => context.push(AppRoutes.healthResult(s.id)),
                    ),
                ],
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
                FilledButton.tonalIcon(
                  key: const Key('addPlanting'),
                  onPressed: () => context.push(AppRoutes.newPlanting),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addPlanting),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
