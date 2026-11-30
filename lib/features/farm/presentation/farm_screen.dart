import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/navigation_guards.dart';
import '../../../data/providers.dart';
import '../domain/district.dart';
import '../domain/farm.dart';
import '../farm_providers.dart';
import 'location_prompt.dart';

/// Where the farm is (GPS or district), irrigation, soil and crops grown.
class FarmScreen extends ConsumerStatefulWidget {
  const FarmScreen({super.key});

  @override
  ConsumerState<FarmScreen> createState() => _FarmScreenState();
}

class _FarmScreenState extends ConsumerState<FarmScreen> {
  Farm? _original;
  Farm? _farm;
  bool _loaded = false;
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _init(Farm? existing, String defaultName) {
    if (_loaded) return;
    _loaded = true;
    _original = existing;
    _farm = existing;
    _name.text = existing?.name ?? defaultName;
    _name.addListener(() => setState(() {}));
  }

  bool get _dirty {
    final f = _current;
    final o = _original;
    if (f == null) return false;
    if (o == null) return true;
    return f.latitude != o.latitude ||
        f.longitude != o.longitude ||
        f.name != o.name ||
        f.irrigated != o.irrigated ||
        f.soil != o.soil ||
        !_sameCrops(f.crops, o.crops);
  }

  static bool _sameCrops(Map<String, DateTime?> a, Map<String, DateTime?> b) =>
      a.length == b.length && a.entries.every((e) => b.containsKey(e.key) && b[e.key] == e.value);

  Farm? get _current => _farm?.copyWith(name: _name.text.trim().isEmpty ? null : _name.text.trim());

  void _setLocation(double lat, double lon, District? district) {
    final base = _farm ??
        Farm(id: 'farm-${DateTime.now().millisecondsSinceEpoch}', name: _name.text, latitude: 0, longitude: 0);
    setState(() => _farm = base.copyWith(
          latitude: roundCoord(lat),
          longitude: roundCoord(lon),
          district: district?.name,
          clearElevation: true,
        ));
  }

  Future<void> _useGps(List<District> districts) async {
    final pos = await askForLocation(context, ref);
    if (pos == null || !mounted) return;
    _setLocation(pos.$1, pos.$2, nearestDistrict(districts, pos.$1, pos.$2));
  }

  Future<void> _save() async {
    final farm = _current;
    if (farm == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).farmNeedsLocation)));
      return;
    }
    await ref.read(farmsProvider.notifier).save(farm);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final farms = ref.watch(farmsProvider);
    final districts = ref.watch(districtsProvider);
    final crops = ref.watch(cropCatalogProvider);
    final regions = ref.watch(regionCatalogProvider).value;
    final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));

    if (!farms.hasValue || !districts.hasValue || !crops.hasValue) {
      return Scaffold(appBar: EasyFarmAppBar(title: l10n.farmTitle), body: const LoadingSkeleton());
    }
    _init(farms.requireValue.active, l10n.farmDefaultName);
    final all = districts.requireValue;
    final farm = _farm;
    District? selected;
    for (final d in all) {
      if (d.name == farm?.district) selected = d;
    }
    final suggested = selected == null ? null : regions?.byId(selected.naturalRegion);
    final current = regionId == null ? null : regions?.byId(regionId);

    return DiscardChangesGuard(
      isDirty: _dirty,
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.farmTitle),
        body: ListView(
          padding: Spacing.screen,
          children: [
            TextField(controller: _name, decoration: InputDecoration(labelText: l10n.farmName)),
            SectionHeader(title: l10n.farmLocation),
            if (selected != null)
              Padding(
                padding: const EdgeInsets.only(bottom: Spacing.md),
                child: Text(l10n.locationNear(selected.name, selected.province), style: theme.textTheme.titleSmall),
              ),
            OutlinedButton.icon(
              key: const Key('useMyLocation'),
              onPressed: () => _useGps(all),
              icon: const Icon(Icons.my_location),
              label: Text(l10n.useMyLocation),
            ),
            const SizedBox(height: Spacing.md),
            DropdownButtonFormField<String>(
              key: const Key('districtDropdown'),
              initialValue: selected?.name,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.orChooseDistrict),
              items: [
                for (final d in all) DropdownMenuItem(value: d.name, child: Text('${d.name} (${d.province})')),
              ],
              onChanged: (name) {
                final d = all.firstWhere((x) => x.name == name);
                _setLocation(d.latitude, d.longitude, d);
              },
            ),
            if (selected != null && suggested != null && current != null && suggested.id != current.id) ...[
              const SizedBox(height: Spacing.md),
              InfoCard(
                icon: Icons.info_outline,
                body: l10n.regionHint(selected.name, l10n.regionOption(suggested.code), l10n.regionOption(current.code)),
                footer: TextButton(onPressed: () => context.push(AppRoutes.regionPicker), child: Text(l10n.changeRegion)),
              ),
            ],
            if (farm != null) ...[
              SectionHeader(title: l10n.farmSoil),
              SegmentedButton<SoilType>(
                segments: [
                  ButtonSegment(value: SoilType.sand, label: Text(l10n.soilSand)),
                  ButtonSegment(value: SoilType.clay, label: Text(l10n.soilClay)),
                ],
                selected: {farm.soil},
                onSelectionChanged: (s) => setState(() => _farm = farm.copyWith(soil: s.first)),
              ),
              const SizedBox(height: Spacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.farmIrrigated),
                value: farm.irrigated,
                onChanged: (v) => setState(() => _farm = farm.copyWith(irrigated: v)),
              ),
              SectionHeader(title: l10n.farmCrops),
              Text(l10n.farmCropsBody, style: theme.textTheme.bodySmall),
              for (final c in crops.requireValue.crops)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: farm.crops.containsKey(c.id),
                  title: Text(c.name),
                  subtitle: farm.crops.containsKey(c.id)
                      ? TextButton.icon(
                          style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
                          icon: const Icon(Icons.event_outlined, size: 18),
                          label: Text(farm.crops[c.id] == null
                              ? l10n.setPlantingDate
                              : l10n.plantedOn(DateFormat('d MMM y').format(farm.crops[c.id]!))),
                          onPressed: () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: farm.crops[c.id] ?? now,
                              firstDate: now.subtract(const Duration(days: 365)),
                              lastDate: now,
                            );
                            if (picked != null) {
                              setState(() => _farm = _farm!.copyWith(crops: {..._farm!.crops, c.id: picked}));
                            }
                          },
                        )
                      : null,
                  onChanged: (on) => setState(() {
                    final next = {...farm.crops};
                    if (on == true) {
                      next[c.id] = null;
                    } else {
                      next.remove(c.id);
                    }
                    _farm = farm.copyWith(crops: next);
                  }),
                ),
            ],
            const SizedBox(height: Spacing.xl),
            FilledButton(key: const Key('saveFarm'), onPressed: _save, child: Text(l10n.saveFarm)),
            const SizedBox(height: Spacing.xl),
          ],
        ),
      ),
    );
  }
}
