import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import 'planting_calendar.dart';

/// Crops tab: the region's recommended crops as a grid, then the other crops.
class CropsScreen extends ConsumerWidget {
  const CropsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
    final data = combineAsync(ref.watch(regionCatalogProvider), ref.watch(cropCatalogProvider));
    final month = DateTime.now().month;

    return BackToHomeTab(
      child: Scaffold(
        appBar: EasyFarmAppBar(
          title: l10n.cropsTitle,
          actions: [
            IconButton(
              key: const Key('openVarietyFinder'),
              tooltip: l10n.finderTitle,
              icon: const Icon(Icons.manage_search),
              onPressed: () => context.push(AppRoutes.varietyFinder),
            ),
          ],
        ),
        body: AsyncValueView<(RegionCatalog, CropCatalog)>(
          value: data,
          onRetry: () => ref
            ..invalidate(regionCatalogProvider)
            ..invalidate(cropCatalogProvider),
          builder: (context, value) {
            final (regions, crops) = value;
            final region = regionId == null ? null : regions.byId(regionId);
            final recommended = [
              for (final rec in region?.recommendations ?? const <RegionRecommendation>[])
                if (crops.byId(rec.cropId) case final crop?) (crop, rec.cardImage),
            ];
            final others = [
              for (final c in crops.crops)
                if (!recommended.any((r) => r.$1.id == c.id)) (c, c.image),
            ];
            return CustomScrollView(
              slivers: [
                if (region != null) ...[
                  _header(l10n.cropsRecommended(l10n.regionOption(region.code))),
                  _grid(context, recommended, month),
                ],
                _header(l10n.cropsOther),
                _grid(context, others, month),
                const SliverToBoxAdapter(child: SizedBox(height: Spacing.xl)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(String title) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
        sliver: SliverToBoxAdapter(child: SectionHeader(title: title)),
      );

  Widget _grid(BuildContext context, List<(Crop, String)> items, int month) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: Spacing.md,
            crossAxisSpacing: Spacing.md,
            childAspectRatio: 0.82,
          ),
          itemCount: items.length,
          itemBuilder: (context, i) => CropTile(crop: items[i].$1, image: items[i].$2, month: month),
        ),
      );
}

class CropTile extends StatelessWidget {
  const CropTile({super.key, required this.crop, required this.image, required this.month});

  final Crop crop;
  final String image;
  final int month;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final timing = plantingTiming(crop, month);
    return Card(
      child: InkWell(
        onTap: () => context.push(AppRoutes.crop(crop.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: Image.asset(image, fit: BoxFit.cover, semanticLabel: crop.name)),
            Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(crop.name, style: theme.textTheme.titleSmall),
                  if (timing == PlantingTiming.now || timing == PlantingTiming.soon) ...[
                    const SizedBox(height: Spacing.xs),
                    StatusChip(
                      status: timing == PlantingTiming.now ? CropStatus.good : CropStatus.watch,
                      label: timing == PlantingTiming.now ? l10n.statusPlantNow : l10n.statusSoon,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
