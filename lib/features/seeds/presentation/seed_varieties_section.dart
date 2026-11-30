import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/widgets/common.dart';
import '../../../data/providers.dart';
import '../domain/seed_recommender.dart';
import '../domain/seed_variety.dart';
import '../seed_providers.dart';
import 'seed_widgets.dart';

/// "Seed varieties" tab content: top 3 for this farm, spread-the-risk for
/// maize, then the full filterable list.
class SeedVarietiesSection extends ConsumerStatefulWidget {
  const SeedVarietiesSection({super.key, required this.cropId});

  final String cropId;

  @override
  ConsumerState<SeedVarietiesSection> createState() => _SeedVarietiesSectionState();
}

class _SeedVarietiesSectionState extends ConsumerState<SeedVarietiesSection> {
  String? _company;
  MaturityGroup? _maturity;
  bool? _irrigated;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final catalog = ref.watch(seedCatalogProvider).value;
    final rec = ref.watch(seedRecommendationProvider(widget.cropId));
    final query = ref.watch(seedQueryProvider(widget.cropId)).value;
    final crops = ref.watch(cropCatalogProvider).value;
    final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
    final region = regionId == null ? null : ref.watch(regionCatalogProvider).value?.byId(regionId);
    final regionLabel = region == null ? null : l10n.regionOption(region.code);
    if (catalog == null || !rec.hasValue) return const LinearProgressIndicator();

    final varieties = catalog.forCrop(widget.cropId);
    final r = rec.requireValue;
    final recommender = SeedRecommender(catalog);
    final filtered = [
      for (final v in varieties)
        if ((_company == null || v.company == _company) &&
            (_maturity == null || v.maturityGroup == _maturity) &&
            (_irrigated == null || (v.regionsFor(irrigated: _irrigated!)?.isNotEmpty ?? false)))
          v,
    ]..sort((a, b) {
        if (a.active != b.active) return a.active ? -1 : 1;
        return a.name.compareTo(b.name);
      });
    final companies = {for (final v in varieties) ?v.company}.toList()..sort();
    final groups = {for (final v in varieties) ?v.maturityGroup}.toList()..sort((a, b) => a.index.compareTo(b.index));

    if (varieties.isEmpty) {
      return Column(children: [
        InfoCard(icon: Icons.storefront_outlined, body: l10n.seedNoVarieties),
        const SizedBox(height: Spacing.md),
        InfoCard(icon: Icons.verified_outlined, body: l10n.seedCertifiedTip),
      ]);
    }

    final spread = r.spread;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.seedTopPicks),
        if (regionId == null)
          InfoCard(body: l10n.seedTopPicksNeedRegion)
        else if (r.top.isEmpty)
          InfoCard(icon: Icons.storefront_outlined, body: l10n.seedNoVarieties)
        else
          for (final p in r.top)
            Padding(
              padding: const EdgeInsets.only(bottom: Spacing.sm),
              child: VarietyCard(pick: p, catalog: catalog, band: query?.band, crops: crops, regionLabel: regionLabel),
            ),
        if (spread != null && (spread.earlier != null || spread.later != null)) ...[
          const SizedBox(height: Spacing.sm),
          InfoCard(
            icon: Icons.pie_chart_outline,
            title: l10n.seedSpreadTitle,
            body: spread.earlier != null && spread.later != null
                ? l10n.seedSpreadFull(spread.main.name, spread.earlier!.name, spread.later!.name)
                : spread.earlier != null
                    ? l10n.seedSpreadEarlier(spread.main.name, spread.earlier!.name)
                    : l10n.seedSpreadLater(spread.main.name, spread.later!.name),
            footer: Text(l10n.seedTryNew, style: theme.textTheme.bodySmall),
          ),
        ],
        const SizedBox(height: Spacing.md),
        InfoCard(icon: Icons.verified_outlined, body: l10n.seedCertifiedTip),
        SectionHeader(title: l10n.seedAllVarieties),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: [
            _FilterMenu<String?>(
              label: l10n.seedFilterCompany,
              value: _company,
              options: {null: l10n.seedAny, for (final c in companies) c: c},
              onChanged: (v) => setState(() => _company = v),
            ),
            _FilterMenu<MaturityGroup?>(
              label: l10n.seedFilterMaturity,
              value: _maturity,
              options: {null: l10n.seedAny, for (final g in groups) g: maturityLabel(l10n, g)},
              onChanged: (v) => setState(() => _maturity = v),
            ),
            _FilterMenu<bool?>(
              label: l10n.seedFilterWater,
              value: _irrigated,
              options: {null: l10n.seedAny, false: l10n.seedDrylandLabel, true: l10n.seedIrrigatedLabel},
              onChanged: (v) => setState(() => _irrigated = v),
            ),
          ],
        ),
        const SizedBox(height: Spacing.sm),
        for (final v in filtered)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.sm),
            child: VarietyCard(
              pick: SeedPick(
                variety: v,
                score: 0,
                reasons: const [],
                days: recommender.daysFor(v, query?.band),
                regionConfirmed: false,
              ),
              catalog: catalog,
              band: query?.band,
              crops: crops,
              showChips: false,
            ),
          ),
        if (!catalog.anySponsored) Text(l10n.seedNotSponsored, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({required this.label, required this.value, required this.options, required this.onChanged});

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: label,
      onSelected: onChanged,
      itemBuilder: (_) => [for (final e in options.entries) PopupMenuItem<T>(value: e.key, child: Text(e.value))],
      child: Chip(
        avatar: const Icon(Icons.filter_list, size: 18),
        label: Text('$label: ${options[value]}'),
      ),
    );
  }
}
