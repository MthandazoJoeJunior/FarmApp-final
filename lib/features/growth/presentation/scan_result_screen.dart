import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../farm/farm_providers.dart';
import '../domain/growth_models.dart';
import '../growth_providers.dart';
import 'growth_widgets.dart';

/// Result of one growth check: status, average, expected band and chart.
class ScanResultScreen extends ConsumerWidget {
  const ScanResultScreen({super.key, required this.scanId});

  final String scanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final district = ref.watch(activeFarmProvider).value?.district;
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.resultTitle),
      body: AsyncValueView(
        value: ref.watch(growthDepsProvider),
        builder: (context, d) {
          final scan = d.growth.scan(scanId);
          final planting = scan == null ? null : d.growth.planting(scan.plantingId);
          if (scan == null || planting == null) return EmptyState(icon: Icons.search_off, title: l10n.loadError);
          final note = switch (scan.status) {
            GrowthStatus.onTrack => l10n.resultOnTrackNote,
            GrowthStatus.ahead => l10n.resultAheadNote,
            GrowthStatus.slightlyBehind || GrowthStatus.behind => l10n.resultBehindNote,
            GrowthStatus.noBenchmark =>
              d.benchmarks.hasHeights(planting.cropId) ? l10n.noBenchmarkDayBody : l10n.noBenchmarkCropBody,
          };
          return ListView(
            padding: Spacing.screen,
            children: [
              InfoCard(
                key: const Key('resultCard'),
                title: l10n.plantingTitle(d.cropName(planting.cropId), planting.fieldName),
                trailing: GrowthStatusChip(scan.status),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(longDate.format(scan.date), style: theme.textTheme.bodySmall),
                    const SizedBox(height: Spacing.sm),
                    Text(l10n.resultAverage(cm(scan.averageCm), scan.plants.length), style: theme.textTheme.titleMedium),
                    if (scan.expectedMinCm != null && scan.day != null)
                      Text(l10n.resultExpected(scan.day!, cm(scan.expectedMinCm!), cm(scan.expectedMaxCm!))),
                    if (scan.status == GrowthStatus.noBenchmark)
                      Text(d.benchmarks.hasHeights(planting.cropId) ? l10n.noBenchmarkDay : l10n.noBenchmarkCrop,
                          style: theme.textTheme.titleSmall),
                    const SizedBox(height: Spacing.sm),
                    Text(note),
                    if (scan.fromPlantingDate && scan.expectedMinCm != null) ...[
                      const SizedBox(height: Spacing.sm),
                      Text(l10n.resultFromPlanting, style: theme.textTheme.bodySmall),
                    ],
                    if (scan.plants.length < 3) ...[
                      const SizedBox(height: Spacing.sm),
                      Text(l10n.resultFewPlants(scan.plants.length), style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              if (scan.needsSurvey) ...[
                const SizedBox(height: Spacing.lg),
                if (scan.surveyDone)
                  FilledButton.icon(
                    key: const Key('seeCauses'),
                    onPressed: () => context.push(AppRoutes.causes(scan.id)),
                    icon: const Icon(Icons.lightbulb_outline),
                    label: Text(l10n.seeCauses),
                  )
                else
                  FilledButton.icon(
                    key: const Key('startSurvey'),
                    onPressed: () => context.push(AppRoutes.survey(scan.id)),
                    icon: const Icon(Icons.quiz_outlined),
                    label: Text(scan.answers.isEmpty ? l10n.startSurvey : l10n.continueSurvey),
                  ),
              ],
              SectionHeader(title: l10n.progressTitle),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: GrowthChart(
                    scans: d.growth.scansFor(planting.id),
                    benchmarks: d.benchmarks.forCrop(planting.cropId).benchmarks,
                  ),
                ),
              ),
              SectionHeader(title: l10n.plantsMeasuredTitle),
              for (final (i, m) in scan.plants.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.straighten),
                  title: Text(l10n.plantHeightLine(i + 1, cm(m.heightCm))),
                  subtitle: m.leafCount == null ? null : Text(l10n.plantLeaves(m.leafCount!)),
                ),
              const SizedBox(height: Spacing.lg),
              DisclaimerBanner(onTalkToExpert: () => context.go(AppRoutes.contactsFor(district))),
            ],
          );
        },
      ),
    );
  }
}
