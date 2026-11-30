import 'package:flutter/material.dart';
import 'package:flutter_fast_forms/flutter_fast_forms.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/colors.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';

/// Manual province + region picker (was `FormPage` in `lib/select_region/selectRegion.dart`).
///
/// Not linked from anywhere, exactly as in the original app (its route id
/// pointed at the automatic picker). Kept at [AppRoutes.manualRegion].
class ManualRegionScreen extends ConsumerStatefulWidget {
  const ManualRegionScreen({super.key});

  @override
  ConsumerState<ManualRegionScreen> createState() => _ManualRegionScreenState();
}

class _ManualRegionScreenState extends ConsumerState<ManualRegionScreen> {
  final _formKey = GlobalKey<FormState>();
  String _regionValue = '';

  void _next(RegionCatalog catalog) {
    for (final r in catalog.regions) {
      if (_regionValue == AppLocalizations.of(context).regionOption(r.code)) {
        ref.read(settingsStoreProvider).setSelectedRegionId(r.id).catchError((_) {});
        context.go(AppRoutes.region(r.id));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ExitGuard(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.appTitle),
        drawer: const AppDrawer(),
        body: SafeArea(
          child: AsyncValueView<RegionCatalog>(
            value: ref.watch(regionCatalogProvider),
            builder: (context, catalog) => SingleChildScrollView(
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: CircleAvatar(
                      backgroundColor: Colors.black,
                      radius: 150,
                      child: CircleAvatar(
                        radius: 150,
                        backgroundImage: AssetImage('assets/images/image_1.png'),
                        backgroundColor: AppColors.avatarBackground,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  FastForm(
                    formKey: _formKey,
                    onChanged: (value) => _regionValue = value['region']?.toString() ?? '',
                    children: [
                      FastFormSection(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        header: const Padding(padding: EdgeInsets.all(12)),
                        children: [
                          FastDropdown<String>(
                            name: 'province',
                            labelText: l10n.selectYourProvince,
                            items: [l10n.myProvince, for (final p in catalog.provinces) p.name],
                            initialValue: l10n.myProvince,
                          ),
                          FastDropdown<String>(
                            name: 'region',
                            labelText: l10n.selectYourRegion,
                            items: [
                              l10n.myRegion,
                              for (final r in catalog.regions) l10n.regionOption(r.code),
                            ],
                            initialValue: l10n.myRegion,
                          ),
                        ],
                      ),
                    ],
                  ),
                  ElevatedButton(onPressed: () => _next(catalog), child: Text(l10n.next)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
