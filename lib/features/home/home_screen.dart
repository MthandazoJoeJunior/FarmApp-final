import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import '../crop_guides/planting_calendar.dart';
import '../seeds/seed_providers.dart';
import '../weather/domain/advice.dart';
import '../weather/presentation/weather_summary_card.dart';
import '../weather/weather_providers.dart';

/// Home tab: greeting, region chip, weather, what to plant now, and the
/// single primary action "Check my crop".
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.now});

  /// For tests; defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(appSettingsProvider);
    final data = combineAsync(ref.watch(regionCatalogProvider), ref.watch(cropCatalogProvider));
    final time = now ?? DateTime.now();
    final report = ref.watch(adviceProvider).value;
    final greeting = time.hour < 12
        ? l10n.greetingMorning
        : time.hour < 17
            ? l10n.greetingAfternoon
            : l10n.greetingEvening;

    return DoubleBackToExit(
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const BrandMark(size: 32),
              const SizedBox(width: Spacing.md),
              Text(l10n.appTitle),
            ],
          ),
        ),
        body: AsyncValueView<(RegionCatalog, CropCatalog)>(
          value: data,
          onRetry: () => ref
            ..invalidate(regionCatalogProvider)
            ..invalidate(cropCatalogProvider),
          builder: (context, value) {
            final (regions, crops) = value;
            final region = settings.regionId == null ? null : regions.byId(settings.regionId!);
            final regionCrops = [
              for (final rec in region?.recommendations ?? const <RegionRecommendation>[])
                ?crops.byId(rec.cropId),
            ];
            // With weather for the farm, use the live planting signal; otherwise the calendar.
            final plantNow = [
              for (final c in regionCrops)
                if (report != null
                    ? report.plantingFor(c.id).signal == PlantingSignal.plantNow
                    : plantingTiming(c, time.month) == PlantingTiming.now)
                  c,
            ];
            final upcoming = plantNow.isEmpty ? nextToPlant(regionCrops, time.month) : const <Crop>[];

            return ListView(
              padding: Spacing.screen,
              children: [
                Text(greeting, style: theme.textTheme.headlineSmall),
                const SizedBox(height: Spacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    key: const Key('regionChip'),
                    avatar: Icon(Icons.place_outlined, color: theme.colorScheme.primary),
                    label: Text(region == null ? l10n.homeChangeRegion : l10n.regionOption(region.code)),
                    tooltip: l10n.homeChangeRegion,
                    onPressed: () => context.push(AppRoutes.regionPicker),
                  ),
                ),
                const SizedBox(height: Spacing.xl),
                const WeatherSummaryCard(),
                const SizedBox(height: Spacing.lg),
                InfoCard(
                  icon: Icons.event_available_outlined,
                  title: l10n.plantNowTitle,
                  body: plantNow.isEmpty
                      ? (upcoming.isEmpty
                          ? l10n.plantNowEmpty
                          : '${l10n.plantNowEmpty}\n${l10n.plantNowNext(upcoming.map((c) => c.name).join(', '))}')
                      : null,
                  child: plantNow.isEmpty
                      ? null
                      : Column(
                          children: [
                            // Region crop + weather signal + top seed variety for the farm.
                            for (final c in plantNow.take(4)) _PlantNowRow(crop: c),
                          ],
                        ),
                ),
                const SizedBox(height: Spacing.lg),
                InfoCard(
                  icon: Icons.center_focus_strong_outlined,
                  title: l10n.checkMyCrop,
                  body: l10n.checkMyCropBody,
                  footer: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => context.go(AppRoutes.scan),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l10n.checkMyCrop),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlantNowRow extends ConsumerWidget {
  const _PlantNowRow({required this.crop});

  final Crop crop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final top = ref.watch(seedRecommendationProvider(crop.id)).value?.top;
    final variety = top == null || top.isEmpty ? null : top.first.variety;
    return ListTile(
      key: Key('plantNow_${crop.id}'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.grass_outlined),
      title: Text(crop.name),
      subtitle: variety == null ? null : Text(l10n.plantNowVariety(variety.name)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(AppRoutes.crop(crop.id)),
    );
  }
}
