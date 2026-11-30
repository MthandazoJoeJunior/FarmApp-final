import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import 'widgets/region_home_widgets.dart';

/// Recommended crops for one natural region.
/// (Replaces `HomeScreen` and `Region2`–`Region5`.)
class RegionHomeScreen extends ConsumerWidget {
  const RegionHomeScreen({super.key, required this.regionId});

  final String regionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final regions = ref.watch(regionCatalogProvider);
    final crops = ref.watch(cropCatalogProvider);
    void back() => context.go(AppRoutes.selectRegion);

    return BackTo(
      location: AppRoutes.selectRegion,
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.appTitle),
        body: AsyncValueView<(RegionCatalog, CropCatalog)>(
          value: combineAsync(regions, crops),
          builder: (context, data) {
            final (regionCatalog, cropCatalog) = data;
            final region = regionCatalog.byId(regionId);
            if (region == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) => back());
              return const SizedBox.shrink();
            }
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeaderWithSearchBox(size: MediaQuery.sizeOf(context), title: region.label),
                  TitleWithUnderline(text: l10n.recommended),
                  Column(
                    children: [
                      for (final rec in region.recommendations)
                        if (cropCatalog.byId(rec.cropId) case final crop?)
                          RecommendedCropCard(
                            image: rec.cardImage,
                            title: crop.name,
                            onTap: () => context.go(AppRoutes.regionCrop(region.id, crop.id)),
                          ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  BackButtonRow(onPressed: back),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
