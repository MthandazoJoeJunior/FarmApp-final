import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import 'widgets/calculators_panel.dart';

/// One crop guide: picture, expandable sections, soil and lime link, calculators.
///
/// With [regionId] it shows that region's guide and goes back to the region
/// screen (was `MaizeRegion1` … `SorghumRegion5`). Without it, it shows the
/// general guide and goes back to region selection (was `MaizeScreen` …).
class CropGuideScreen extends ConsumerWidget {
  const CropGuideScreen({super.key, required this.cropId, this.regionId});

  final String cropId;
  final String? regionId;

  String get _backLocation =>
      regionId == null ? AppRoutes.selectRegion : AppRoutes.region(regionId!);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(ref.watch(cropCatalogProvider), ref.watch(regionCatalogProvider));
    void back() => context.go(_backLocation);

    return BackTo(
      location: _backLocation,
      child: AsyncValueView<(CropCatalog, RegionCatalog)>(
        value: data,
        builder: (context, value) {
          final (crops, regions) = value;
          final crop = crops.byId(cropId);
          if (crop == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => back());
            return const Scaffold();
          }
          final region = regionId == null ? null : regions.byId(regionId!);
          final guide = crop.guideFor(region?.guideKey);
          return Scaffold(
            appBar: EasyFarmAppBar(title: guide.title),
            body: SingleChildScrollView(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 110,
                    backgroundImage: AssetImage(guide.image),
                    backgroundColor: AppColors.avatarBackground,
                    foregroundColor: Colors.white,
                  ),
                  for (final section in guide.sections)
                    ExpandableSection(
                      title: section.title,
                      children: [ListTile(title: Text(section.body, style: AppTextStyles.body))],
                    ),
                  ListTile(
                    leading: const Icon(Icons.landscape_outlined),
                    title: Text(AppLocalizations.of(context).soilAndLimeOpen, style: AppTextStyles.tileTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.soilAndLime),
                  ),
                  CalculatorsPanel(showMaizeYield: crop.id == 'maize'),
                  BackButtonRow(onPressed: back),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
