import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/navigation_guards.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import '../farm/domain/district.dart';
import '../farm/farm_providers.dart';
import '../farm/presentation/location_prompt.dart';

/// Pick a natural region. A province only narrows the list: provinces span
/// several regions, so the farmer always makes the final choice.
///
/// Opened from onboarding (then goes to Home) or from Home / More (then
/// pops back with the new region applied).
class RegionPickerScreen extends ConsumerStatefulWidget {
  const RegionPickerScreen({super.key, this.fromOnboarding = false});

  final bool fromOnboarding;

  @override
  ConsumerState<RegionPickerScreen> createState() => _RegionPickerScreenState();
}

class _RegionPickerScreenState extends ConsumerState<RegionPickerScreen> {
  String? _province;
  late String? _selected = ref.read(appSettingsProvider).regionId;

  bool get _dirty => !widget.fromOnboarding && _selected != ref.read(appSettingsProvider).regionId;

  Future<void> _confirm() async {
    final id = _selected;
    if (id == null) return;
    await ref.read(appSettingsProvider.notifier).chooseRegion(id);
    if (!mounted) return;
    if (widget.fromOnboarding || !context.canPop()) {
      context.go(AppRoutes.home);
    } else {
      context.pop();
    }
  }

  String? _hint;

  /// Phone location (or the saved farm) -> nearest district -> its usual
  /// region, pre-selected for the farmer to confirm.
  Future<void> _useLocation(RegionCatalog catalog) async {
    final l10n = AppLocalizations.of(context);
    final districts = await ref.read(districtsProvider.future);
    if (!mounted) return;
    final farm = ref.read(activeFarmProvider).value;
    final pos = farm != null ? (farm.latitude, farm.longitude) : await askForLocation(context, ref);
    if (pos == null || !mounted) return;
    final d = nearestDistrict(districts, pos.$1, pos.$2);
    final region = d == null ? null : catalog.byId(d.naturalRegion);
    if (d == null || region == null) return;
    setState(() {
      _province = catalog.provinces.any((p) => p.name == d.province) ? d.province : null;
      _selected = region.id;
      _hint = l10n.regionFromLocation(d.name, l10n.regionOption(region.code));
    });
  }

  static String rainfall(AppLocalizations l10n, Region r) {
    final min = r.rainfallMinMm, max = r.rainfallMaxMm;
    if (min != null && max != null) return l10n.rainfallRange(min, max);
    if (min != null) return l10n.rainfallAbove(min);
    return l10n.rainfallBelow(max!);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return DiscardChangesGuard(
      isDirty: _dirty,
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.regionPickerTitle),
        body: AsyncValueView<RegionCatalog>(
          value: ref.watch(regionCatalogProvider),
          onRetry: () => ref.invalidate(regionCatalogProvider),
          builder: (context, catalog) {
            final inProvince = _province == null ? null : catalog.regionsInProvince(_province!);
            final shown = inProvince ?? catalog.regions;
            return ListView(
              padding: Spacing.screen,
              children: [
                Text(l10n.regionPickerIntro, style: theme.textTheme.bodyLarge),
                const SizedBox(height: Spacing.lg),
                OutlinedButton.icon(
                  key: const Key('regionUseLocation'),
                  onPressed: () => _useLocation(catalog),
                  icon: const Icon(Icons.my_location),
                  label: Text(l10n.useMyLocation),
                ),
                if (_hint != null) ...[
                  const SizedBox(height: Spacing.md),
                  InfoCard(icon: Icons.place_outlined, body: _hint),
                ],
                const SizedBox(height: Spacing.lg),
                // Rebuilt when the province is set from the location.
                KeyedSubtree(
                  key: ValueKey(_province),
                  child: DropdownButtonFormField<String?>(
                  key: const Key('provinceDropdown'),
                  initialValue: _province,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.regionPickerProvinceLabel),
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(l10n.regionPickerProvinceNone)),
                    for (final p in catalog.provinces)
                      DropdownMenuItem<String?>(value: p.name, child: Text(p.name)),
                  ],
                  onChanged: (value) => setState(() {
                    _province = value;
                    final options = value == null ? null : catalog.regionsInProvince(value);
                    if (options != null && options.length == 1) _selected = options.single.id;
                  }),
                ),
                ),
                if (inProvince != null) ...[
                  const SizedBox(height: Spacing.md),
                  Text(
                    l10n.regionPickerProvinceHint(_province!, inProvince.length),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: Spacing.lg),
                RadioGroup<String>(
                  groupValue: _selected,
                  onChanged: (id) => setState(() => _selected = id),
                  child: Column(
                    children: [
                      for (final region in shown)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Spacing.md),
                          child: Card(
                            child: RadioListTile<String>(
                              value: region.id,
                              title: Text(l10n.regionOption(region.code)),
                              subtitle: Text('${rainfall(l10n, region)}\n${region.description}'),
                              isThreeLine: true,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Text(l10n.regionPickerAskExpert, style: theme.textTheme.bodySmall),
                const SizedBox(height: Spacing.xxl),
              ],
            );
          },
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: FilledButton(
              onPressed: _selected == null ? null : _confirm,
              child: Text(l10n.regionPickerConfirm),
            ),
          ),
        ),
      ),
    );
  }
}
