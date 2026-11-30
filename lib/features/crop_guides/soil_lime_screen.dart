import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/text_styles.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../data/models/crop.dart';
import '../../data/providers.dart';

/// "Soil and lime" page shared by all crop guides. Opened on top of a guide,
/// so the back button returns to that guide.
class SoilLimeScreen extends ConsumerWidget {
  const SoilLimeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.soilAndLimeTitle),
      body: AsyncValueView<CropCatalog>(
        value: ref.watch(cropCatalogProvider),
        builder: (context, catalog) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final fact in catalog.soilAndLime.facts)
              ListTile(
                leading: const Icon(Icons.eco_outlined),
                title: Text(fact.text, style: AppTextStyles.body),
                subtitle: Text(
                  l10n.sourceRef(catalog.sources[fact.source.file] ?? fact.source.file, fact.source.page),
                  style: AppTextStyles.caption,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.guidanceNote, style: AppTextStyles.caption),
            ),
          ],
        ),
      ),
    );
  }
}
