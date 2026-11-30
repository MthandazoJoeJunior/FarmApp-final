import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../data/models/crop.dart';
import '../../data/providers.dart';
import 'crop_guide_screen.dart';

/// "Soil and lime" page shared by all crop guides.
class SoilLimeScreen extends ConsumerWidget {
  const SoilLimeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.soilAndLimeTitle),
      body: AsyncValueView<CropCatalog>(
        value: ref.watch(cropCatalogProvider),
        onRetry: () => ref.invalidate(cropCatalogProvider),
        builder: (context, catalog) {
          final children = [
            for (final fact in catalog.soilAndLime.facts) FactCard(fact: fact, sources: catalog.sources),
            DisclaimerBanner(onTalkToExpert: () => context.go(AppRoutes.contacts)),
          ];
          return ListView.separated(
            padding: Spacing.screen,
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
            itemBuilder: (_, i) => children[i],
          );
        },
      ),
    );
  }
}
