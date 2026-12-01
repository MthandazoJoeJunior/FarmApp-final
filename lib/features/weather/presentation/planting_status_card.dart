import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../crop_guides/planting_status.dart';
import '../../farm/farm_providers.dart';

/// Chip colour and words for a planting status. Shared by the crop grid,
/// Home and the crop guide so they always say the same thing.
(CropStatus, String)? plantingChip(AppLocalizations l10n, PlantingView kind) => switch (kind) {
      PlantingView.plantNow => (CropStatus.good, l10n.signalPlantNow),
      PlantingView.plantingTime => (CropStatus.good, l10n.signalPlantingTime),
      PlantingView.wait => (CropStatus.watch, l10n.signalWait),
      PlantingView.soon => (CropStatus.watch, l10n.signalSoon),
      PlantingView.late => (CropStatus.actNow, l10n.signalLate),
      PlantingView.notNow || PlantingView.unknown => null,
    };

/// Live "Plant now / Wait" for one crop, shown on the crop guide's first tab.
class PlantingStatusCard extends ConsumerWidget {
  const PlantingStatusCard({super.key, required this.cropId});

  final String cropId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final view = ref.watch(cropPlantingViewProvider(cropId));
    final noFarm = ref.watch(activeFarmProvider).value == null;
    if (view.kind == PlantingView.unknown) {
      return noFarm
          ? InfoCard(
              icon: Icons.wb_sunny_outlined,
              title: l10n.plantingStatusTitle,
              body: l10n.plantingNeedsFarm,
              footer: OutlinedButton(onPressed: () => context.push(AppRoutes.farm), child: Text(l10n.setFarmLocation)),
            )
          : const SizedBox.shrink();
    }
    final chip = plantingChip(l10n, view.kind);
    final body = view.advice?.explanation ??
        switch (view.kind) {
          PlantingView.plantingTime => l10n.plantingTimeBody,
          PlantingView.soon => l10n.plantSoonBody,
          _ => l10n.outOfWindowBody,
        };
    return InfoCard(
      key: Key('plantingStatus_$cropId'),
      icon: Icons.wb_sunny_outlined,
      title: l10n.plantingStatusTitle,
      trailing: chip == null ? null : StatusChip(status: chip.$1, label: chip.$2),
      onTap: view.fromWeather ? () => context.push(AppRoutes.weather) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (chip == null) Text(l10n.signalOutOfWindow, style: theme.textTheme.titleSmall),
          Text(body, style: theme.textTheme.bodyMedium),
          if (view.kind == PlantingView.plantNow) ...[
            const SizedBox(height: Spacing.sm),
            Text(l10n.hoeTest, style: theme.textTheme.bodySmall),
          ],
          if (!view.fromWeather && noFarm) ...[
            const SizedBox(height: Spacing.sm),
            OutlinedButton(onPressed: () => context.push(AppRoutes.farm), child: Text(l10n.setFarmLocation)),
          ],
        ],
      ),
    );
  }
}
