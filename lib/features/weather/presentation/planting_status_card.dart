import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../farm/farm_providers.dart';
import '../domain/advice.dart';
import '../weather_providers.dart';

/// Live "Plant now / Wait" for one crop, shown on the crop guide's Planting tab.
class PlantingStatusCard extends ConsumerWidget {
  const PlantingStatusCard({super.key, required this.cropId});

  final String cropId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final farm = ref.watch(activeFarmProvider);
    if (farm.hasValue && farm.value == null) {
      return InfoCard(
        icon: Icons.wb_sunny_outlined,
        title: l10n.plantingStatusTitle,
        body: l10n.plantingNeedsFarm,
        footer: OutlinedButton(onPressed: () => context.push(AppRoutes.farm), child: Text(l10n.setFarmLocation)),
      );
    }
    final report = ref.watch(adviceProvider);
    final status = report.value?.plantingFor(cropId);
    if (status == null || status.signal == PlantingSignal.unknown) {
      return report.isLoading ? const LinearProgressIndicator() : const SizedBox.shrink();
    }
    final (chip, label) = switch (status.signal) {
      PlantingSignal.plantNow => (CropStatus.good, l10n.signalPlantNow),
      PlantingSignal.wait => (CropStatus.watch, l10n.signalWait),
      PlantingSignal.late => (CropStatus.actNow, l10n.signalLate),
      _ => (null, l10n.signalOutOfWindow),
    };
    return InfoCard(
      key: Key('plantingStatus_$cropId'),
      icon: Icons.wb_sunny_outlined,
      title: l10n.plantingStatusTitle,
      trailing: chip == null ? null : StatusChip(status: chip, label: label),
      onTap: () => context.push(AppRoutes.weather),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (chip == null) Text(label, style: theme.textTheme.titleSmall),
          Text(status.advice?.explanation ?? l10n.outOfWindowBody, style: theme.textTheme.bodyMedium),
          if (status.signal == PlantingSignal.plantNow) ...[
            const SizedBox(height: Spacing.sm),
            Text(l10n.hoeTest, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
