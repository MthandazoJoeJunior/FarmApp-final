import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';

/// Start screen: pick a province, see the estimated region, tap Next.
/// (Was `SelectYourRegion` in `lib/select_region/selectRegionAuto.dart`.)
class RegionSelectScreen extends ConsumerStatefulWidget {
  const RegionSelectScreen({super.key});

  @override
  ConsumerState<RegionSelectScreen> createState() => _RegionSelectScreenState();
}

class _RegionSelectScreenState extends ConsumerState<RegionSelectScreen> {
  /// Null means the "My Province" placeholder is selected.
  String? _province;
  Region? _region;

  void _next() {
    final region = _region;
    if (region == null) return;
    ref.read(settingsStoreProvider).setSelectedRegionId(region.id).catchError((_) {});
    context.go(AppRoutes.region(region.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(regionCatalogProvider);
    return ExitGuard(
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.appTitle),
        drawer: const AppDrawer(),
        body: SafeArea(
          child: AsyncValueView<RegionCatalog>(
            value: catalog,
            builder: (context, regions) => ListView(
              children: [
                const SizedBox(height: 40),
                const CircleAvatar(
                  radius: 120,
                  backgroundImage: AssetImage('assets/images/image_1.png'),
                  backgroundColor: AppColors.avatarBackground,
                  foregroundColor: Colors.white,
                ),
                const SizedBox(height: 40),
                Center(
                  child: SizedBox(
                    width: MediaQuery.sizeOf(context).width * 0.93,
                    child: DropdownButtonFormField<String?>(
                      key: const Key('provinceDropdown'),
                      decoration: InputDecoration(
                        alignLabelWithHint: true,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(width: 1, color: AppColors.primary),
                        ),
                      ),
                      initialValue: _province,
                      icon: const Icon(Icons.arrow_downward),
                      style: const TextStyle(color: Colors.black),
                      onChanged: (value) => setState(() {
                        _province = value;
                        _region = value == null ? null : regions.estimateForProvince(value);
                      }),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(l10n.myProvince, style: AppTextStyles.picker),
                        ),
                        for (final p in regions.provinces)
                          DropdownMenuItem<String?>(
                            value: p.name,
                            child: Text(p.name, style: AppTextStyles.picker),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Center(
                  child: Text(l10n.estimateRegion(_region?.code ?? ''), style: AppTextStyles.picker),
                ),
                const SizedBox(height: 30),
                Center(
                  child: ElevatedButton(onPressed: _next, child: Text(l10n.next)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
