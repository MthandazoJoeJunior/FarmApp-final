import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../farm/farm_providers.dart';
import '../domain/growth_benchmarks.dart';
import '../growth_providers.dart';
import '../../health/domain/health_models.dart';
import '../../health/health_providers.dart';
import '../../health/presentation/health_widgets.dart';
import 'growth_widgets.dart';

/// One planting: what to expect today, stages, progress chart and its scans.
class PlantingDetailScreen extends ConsumerWidget {
  const PlantingDetailScreen({super.key, required this.plantingId});

  final String plantingId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deletePlanting),
        content: Text(l10n.deletePlantingBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.delete)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    context.pop();
    await ref.read(growthProvider.notifier).deletePlanting(plantingId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = ref.watch(clockProvider)();
    final deps = ref.watch(growthDepsProvider);
    final planting = deps.value?.growth.planting(plantingId);
    return Scaffold(
      appBar: EasyFarmAppBar(
        title: planting == null ? l10n.growthCheckTitle : deps.requireValue.cropName(planting.cropId),
        actions: [
          if (planting != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.editPlanting,
              onPressed: () => context.push(AppRoutes.editPlanting(plantingId)),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.deletePlanting,
              onPressed: () => _delete(context, ref),
            ),
          ],
        ],
      ),
      body: AsyncValueView(
        value: deps,
        builder: (context, d) {
          final p = d.growth.planting(plantingId);
          if (p == null) return EmptyState(icon: Icons.search_off, title: l10n.loadError);
          final crop = d.benchmarks.forCrop(p.cropId);
          final expectation = d.benchmarks.expectationFor(p, today);
          final scans = d.growth.scansFor(p.id);
          final healthScans = [
            for (final h in ref.watch(healthProvider).value ?? const <HealthScan>[])
              if (h.plantingId == p.id) h,
          ]..sort((x, y) => y.date.compareTo(x.date));
          final variety = d.varietyName(p);
          final mature = d.benchmarks.matureHeightFor(p.cropId, variety);
          final stages = d.benchmarks.stagesFor(p);
          final current = [for (final s in stages) if (s.isCurrent(today)) s];
          final upcoming = [for (final s in stages) if (s.isUpcoming(today)) s]..sort((a, b) => a.from.compareTo(b.from));

          String stageDates(DatedStage s) => s.to == null
              ? l10n.stageFrom(shortDate.format(s.from))
              : l10n.stageDates(shortDate.format(s.from), shortDate.format(s.to!));

          return ListView(
            padding: Spacing.screen,
            children: [
              InfoCard(
                icon: Icons.grass_outlined,
                title: l10n.plantingTitle(d.cropName(p.cropId), p.fieldName),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (variety != null) Text(l10n.knownVariety(variety)),
                    Text(l10n.plantedOn(longDate.format(p.plantingDate))),
                    Text(p.emergenceDate == null
                        ? l10n.emergenceNotRecorded
                        : l10n.emergedOn(longDate.format(p.emergenceDate!))),
                    if (p.areaHa != null) Text(l10n.areaHa(cm(p.areaHa!))),
                    Text(p.irrigated ? l10n.fieldIrrigated : l10n.seedDrylandLabel),
                    if (p.emergenceDate == null) ...[
                      const SizedBox(height: Spacing.sm),
                      TextButton.icon(
                        onPressed: () => context.push(AppRoutes.editPlanting(p.id)),
                        icon: const Icon(Icons.event_available_outlined),
                        label: Text(l10n.addEmergenceTip),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: Spacing.md),
              _ExpectationCard(expectation: expectation, key: const Key('expectationCard')),
              if (mature != null) ...[
                const SizedBox(height: Spacing.md),
                InfoCard(
                  icon: Icons.height,
                  title: l10n.matureHeight(mature.variety, cm(mature.heightCm)),
                  footer: mature.source == null
                      ? null
                      : Text(l10n.causeSources(sourceList(d.crops, [mature.source!])), style: theme.textTheme.bodySmall),
                ),
              ],
              if (current.isNotEmpty || upcoming.isNotEmpty) ...[
                SectionHeader(title: l10n.stagesTitle),
                Card(
                  child: Column(
                    children: [
                      for (final s in current)
                        ListTile(
                          leading: Chip(label: Text(l10n.stageNow)),
                          title: Text(s.marker.label),
                          subtitle: Text([stageDates(s), ?s.marker.note].join('\n')),
                        ),
                      for (final s in upcoming.take(2))
                        ListTile(
                          leading: Chip(label: Text(l10n.stageNext)),
                          title: Text(s.marker.label),
                          subtitle: Text(stageDates(s)),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.md),
                        child: Text(
                          l10n.causeSources(sourceList(d.crops, [
                            for (final s in [...current, ...upcoming.take(2)])
                              if (s.marker.source != null) s.marker.source!,
                          ])),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (scans.isNotEmpty) ...[
                SectionHeader(title: l10n.progressTitle),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.lg),
                    child: GrowthChart(scans: scans, benchmarks: crop.benchmarks),
                  ),
                ),
              ],
              SectionHeader(title: l10n.scansTitle),
              if (scans.isEmpty) Text(l10n.noScansYet),
              for (final s in scans.reversed)
                Card(
                  child: ListTile(
                    key: Key('scan_${s.id}'),
                    title: Text(longDate.format(s.date)),
                    subtitle: Text(l10n.resultAverage(cm(s.averageCm), s.plants.length)),
                    trailing: GrowthStatusChip(s.status),
                    onTap: () => context.push(AppRoutes.growthResult(s.id)),
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              FilledButton.icon(
                key: const Key('newGrowthCheck'),
                onPressed: () => context.push(AppRoutes.measure(p.id)),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(l10n.newGrowthCheck),
              ),
              const SizedBox(height: Spacing.sm),
              OutlinedButton.icon(
                key: const Key('checkMyCropPlanting'),
                onPressed: () => context.push(AppRoutes.healthCheck(plantingId: p.id)),
                icon: const Icon(Icons.healing_outlined),
                label: Text(l10n.checkMyCropButton),
              ),
              if (healthScans.isNotEmpty) ...[
                SectionHeader(title: l10n.healthHistory),
                for (final s in healthScans)
                  HealthScanTile(
                    scan: s,
                    cropName: d.cropName(s.cropId),
                    onTap: () => context.push(AppRoutes.healthResult(s.id)),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ExpectationCard extends StatelessWidget {
  const _ExpectationCard({super.key, required this.expectation});

  final Expectation expectation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = expectation;
    final dayLine = e.fromPlantingDate ? l10n.dayFromPlanting(e.day) : l10n.dayAfterEmergence(e.day);
    return switch (e) {
      ExpectedBand() => InfoCard(
          icon: Icons.straighten,
          title: l10n.expectedNow(cm(e.minCm), cm(e.maxCm)),
          body: [dayLine, ?e.benchmark.leafStage].join('\n'),
        ),
      NoBenchmark(reason: NoBenchmarkReason.noCropData) =>
        InfoCard(icon: Icons.info_outline, title: l10n.noBenchmarkCrop, body: '$dayLine\n${l10n.noBenchmarkCropBody}'),
      NoBenchmark(reason: NoBenchmarkReason.noDataForDay) =>
        InfoCard(icon: Icons.info_outline, title: l10n.noBenchmarkDay, body: '$dayLine\n${l10n.noBenchmarkDayBody}'),
      NoBenchmark(reason: NoBenchmarkReason.beforeEmergence) =>
        InfoCard(icon: Icons.info_outline, title: l10n.beforeEmergence),
    };
  }
}

