import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/region.dart';
import '../../../data/providers.dart';
import '../../farm/domain/district.dart';
import '../../farm/farm_providers.dart';
import '../../weather/domain/weather_models.dart';
import '../domain/seed_recommender.dart';
import '../seed_providers.dart';
import 'seed_widgets.dart';

/// Province → district → natural region → crop → season → water →
/// drought-resilient → results (the flow of Seed Co's online Variety Finder).
class VarietyFinderScreen extends ConsumerStatefulWidget {
  const VarietyFinderScreen({super.key});

  @override
  ConsumerState<VarietyFinderScreen> createState() => _VarietyFinderScreenState();
}

class _VarietyFinderScreenState extends ConsumerState<VarietyFinderScreen> {
  bool _init = false;
  String? _province;
  String? _district;
  String? _regionId;
  String _cropId = 'maize';
  Season _season = Season.summer;
  bool _irrigated = false;
  bool _droughtOnly = false;
  DateTime? _plantingDate;

  static const winterCrops = {'wheat'};

  void _prefill(List<District> districts) {
    if (_init) return;
    _init = true;
    final farm = ref.read(activeFarmProvider).value;
    _regionId = ref.read(appSettingsProvider).regionId;
    _irrigated = farm?.irrigated ?? false;
    _plantingDate = dateOnly(ref.read(clockProvider)());
    for (final d in districts) {
      if (d.name == farm?.district) {
        _district = d.name;
        _province = d.province;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final districts = ref.watch(districtsProvider);
    final regions = ref.watch(regionCatalogProvider);
    final crops = ref.watch(cropCatalogProvider);
    final catalog = ref.watch(seedCatalogProvider);
    if (!districts.hasValue || !regions.hasValue || !crops.hasValue || !catalog.hasValue) {
      return Scaffold(appBar: EasyFarmAppBar(title: l10n.finderTitle), body: const LoadingSkeleton());
    }
    _prefill(districts.requireValue);
    final allDistricts = districts.requireValue;
    final provinces = {for (final d in allDistricts) d.province}.toList()..sort();
    final inProvince = [for (final d in allDistricts) if (d.province == _province) d];
    final regionCatalog = regions.requireValue;
    final cropList = [
      for (final c in crops.requireValue.crops)
        if ((_season == Season.winter) == winterCrops.contains(c.id)) c,
    ];
    if (!cropList.any((c) => c.id == _cropId) && cropList.isNotEmpty) _cropId = cropList.first.id;

    final base = ref.watch(seedQueryProvider(_cropId)).value;
    final region = _regionId == null ? null : regionCatalog.byId(_regionId!);
    final query = SeedQuery(
      cropId: _cropId,
      regionId: _regionId,
      irrigated: _irrigated,
      plantingDate: _plantingDate,
      seasonEnd: _season == Season.summer ? region?.seasonEnd : null,
      outlookPercent: base?.outlookPercent,
      band: base?.band,
      droughtResilientOnly: _droughtOnly,
    );
    final result = SeedRecommender(catalog.requireValue).recommend(query);
    final shown = result.all.where((p) => p.regionConfirmed).toList();
    final list = shown.isNotEmpty ? shown : result.all;

    Widget dropdown<T>({
      required Key key,
      required String label,
      required T? value,
      required List<DropdownMenuItem<T>> items,
      required ValueChanged<T?> onChanged,
    }) =>
        Padding(
          padding: const EdgeInsets.only(bottom: Spacing.md),
          child: KeyedSubtree(
            key: ValueKey('$key-$value'),
            child: DropdownButtonFormField<T>(
              key: key,
              initialValue: value,
              isExpanded: true,
              decoration: InputDecoration(labelText: label),
              items: items,
              onChanged: onChanged,
            ),
          ),
        );

    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.finderTitle),
      body: ListView(
        padding: Spacing.screen,
        children: [
          Text(l10n.finderIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: Spacing.lg),
          dropdown<String>(
            key: const Key('finderProvince'),
            label: l10n.finderProvince,
            value: _province,
            items: [for (final p in provinces) DropdownMenuItem(value: p, child: Text(p))],
            onChanged: (p) => setState(() {
              _province = p;
              _district = null;
            }),
          ),
          dropdown<String>(
            key: const Key('finderDistrict'),
            label: l10n.finderDistrict,
            value: _district,
            items: [for (final d in inProvince) DropdownMenuItem(value: d.name, child: Text(d.name))],
            onChanged: (name) => setState(() {
              _district = name;
              // Suggest the district's usual region; the farmer can change it.
              final d = inProvince.firstWhere((x) => x.name == name);
              _regionId = d.naturalRegion;
            }),
          ),
          dropdown<String>(
            key: const Key('finderRegion'),
            label: l10n.finderRegion,
            value: _regionId,
            items: [for (final Region r in regionCatalog.regions) DropdownMenuItem(value: r.id, child: Text(l10n.regionOption(r.code)))],
            onChanged: (id) => setState(() => _regionId = id),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.md),
            child: SegmentedButton<Season>(
              segments: [
                ButtonSegment(value: Season.summer, label: Text(l10n.seasonSummer)),
                ButtonSegment(value: Season.winter, label: Text(l10n.seasonWinter)),
              ],
              selected: {_season},
              onSelectionChanged: (s) => setState(() {
                _season = s.first;
                if (_season == Season.winter) _irrigated = true;
              }),
            ),
          ),
          dropdown<String>(
            key: const Key('finderCrop'),
            label: l10n.finderCrop,
            value: _cropId,
            items: [for (final c in cropList) DropdownMenuItem(value: c.id, child: Text(c.name))],
            onChanged: (id) => setState(() => _cropId = id ?? _cropId),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.md),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l10n.seedDrylandLabel)),
                ButtonSegment(value: true, label: Text(l10n.seedIrrigatedLabel)),
              ],
              selected: {_irrigated},
              onSelectionChanged: (s) => setState(() => _irrigated = s.first),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(l10n.finderPlantingDate),
            subtitle: Text(_plantingDate == null ? '–' : DateFormat('d MMM y').format(_plantingDate!)),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: _plantingDate ?? now,
                firstDate: now.subtract(const Duration(days: 120)),
                lastDate: now.add(const Duration(days: 365)),
              );
              if (picked != null) setState(() => _plantingDate = dateOnly(picked));
            },
          ),
          SwitchListTile(
            key: const Key('finderDroughtOnly'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.finderDroughtOnly),
            value: _droughtOnly,
            onChanged: (v) => setState(() => _droughtOnly = v),
          ),
          SectionHeader(title: l10n.finderResults(list.length)),
          if (list.isEmpty) InfoCard(icon: Icons.storefront_outlined, body: l10n.seedNoVarieties),
          for (final p in list)
            Padding(
              padding: const EdgeInsets.only(bottom: Spacing.sm),
              child: VarietyCard(
                pick: p,
                catalog: catalog.requireValue,
                band: query.band,
                crops: crops.requireValue,
                regionLabel: region == null ? null : l10n.regionOption(region.code),
              ),
            ),
          const SizedBox(height: Spacing.sm),
          InfoCard(icon: Icons.verified_outlined, body: l10n.seedCertifiedTip),
          const SizedBox(height: Spacing.sm),
          Text(l10n.seedNotSponsored, style: theme.textTheme.bodySmall),
          const SizedBox(height: Spacing.xl),
        ],
      ),
    );
  }
}
