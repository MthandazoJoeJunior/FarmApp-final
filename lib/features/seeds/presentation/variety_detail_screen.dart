import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/launch.dart';
import '../../../core/widgets/common.dart';
import '../../../data/providers.dart';
import '../domain/seed_recommender.dart';
import '../domain/seed_variety.dart';
import '../seed_providers.dart';
import 'seed_widgets.dart';

/// Every field of one variety, its sources and how to get it.
class VarietyDetailScreen extends ConsumerStatefulWidget {
  const VarietyDetailScreen({super.key, required this.varietyId});

  final String varietyId;

  @override
  ConsumerState<VarietyDetailScreen> createState() => _VarietyDetailScreenState();
}

class _VarietyDetailScreenState extends ConsumerState<VarietyDetailScreen> {
  int _expectedYield = 5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final catalog = ref.watch(seedCatalogProvider);
    final crops = ref.watch(cropCatalogProvider).value;

    return AsyncValueView<SeedCatalog>(
      value: catalog,
      onRetry: () => ref.invalidate(seedCatalogProvider),
      builder: (context, catalog) {
        final v = catalog.byId(widget.varietyId);
        if (v == null) {
          return Scaffold(appBar: EasyFarmAppBar(title: l10n.finderTitle), body: ErrorState(message: l10n.loadError));
        }
        final query = ref.watch(seedQueryProvider(v.cropId)).value;
        final days = SeedRecommender(catalog).daysFor(v, query?.band);
        final company = catalog.company(v.company);
        final regionNames = {for (final r in ref.watch(regionCatalogProvider).value?.regions ?? const []) r.id: l10n.regionOption(r.code)};
        String regions(List<String>? ids) =>
            ids == null ? l10n.seedNotPublished : (ids.isEmpty ? '–' : ids.map((id) => regionNames[id] ?? id).join(', '));
        final noTolerant = [
          for (final d in crops?.byId(v.cropId)?.diseases ?? const []) if (d.noTolerantVarieties) d.name,
        ];
        final population = v.cropId == 'maize' ? catalog.populationTable.targetFor(v, _expectedYield) : null;
        final fmt = NumberFormat.decimalPattern();

        Widget row(String label, String value) => Padding(
              padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
                  Expanded(flex: 3, child: Text(value, style: theme.textTheme.bodyMedium)),
                ],
              ),
            );

        final maturity = maturityWithAnimal(l10n, v, catalog);
        final children = <Widget>[
          if (!v.active) InfoCard(icon: Icons.history, body: l10n.seedInactive),
          if (v.needsReview) InfoCard(icon: Icons.fact_check_outlined, body: l10n.seedNeedsReview),
          InfoCard(
            child: Column(
              children: [
                row(l10n.seedDetailCompany, [v.company ?? l10n.seedCompanyUnknown, if (v.brand != null && v.brand != v.company) '(${v.brand})'].join(' ')),
                if (maturity.isNotEmpty) row(l10n.seedDetailMaturity, maturity),
                row(
                  l10n.seedDetailDays,
                  days == null
                      ? l10n.seedNotPublished
                      : [
                          l10n.seedDays(days.toString()),
                          if (query?.band case final band? when v.daysByBand?[band] != null) '(${bandLabel(l10n, band)})',
                          if (v.daysNote != null) '— ${v.daysNote}',
                        ].join(' '),
                ),
                row(l10n.seedDetailRegionsDryland, regions(v.regionsDryland)),
                row(l10n.seedDetailRegionsIrrigated, regions(v.regionsIrrigated)),
                row(l10n.seedDetailYield, v.yieldPotentialTHa == null ? l10n.seedNotPublished : [l10n.seedYield(fmtNumber(v.yieldPotentialTHa!)), ?v.yieldNote].join(' — ')),
                if (v.seedRateKgHa != null) row(l10n.seedDetailSeedRate, l10n.seedKgHa(v.seedRateKgHa.toString())),
                if (v.plantPopulationPerHa != null) row(l10n.seedDetailPopulation, l10n.seedPlantsHa(fmt.format(v.plantPopulationPerHa))),
                if (v.growthHabit != null) row(l10n.seedDetailGrowth, v.growthHabit!),
              ],
            ),
          ),
          if (v.cropId == 'maize' && v.company == 'Seed Co')
            InfoCard(
              icon: Icons.grass_outlined,
              title: l10n.seedDetailPopulation,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${l10n.seedExpectedYield}: $_expectedYield t/ha', style: theme.textTheme.bodyMedium),
                  Slider(
                    value: _expectedYield.toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    label: '$_expectedYield t/ha',
                    onChanged: (x) => setState(() => _expectedYield = x.round()),
                  ),
                  Text(
                    population == null
                        ? l10n.seedPopulationNoValue(_expectedYield)
                        : l10n.seedPopulationForYield(_expectedYield, fmt.format(population)),
                    style: theme.textTheme.titleSmall,
                  ),
                ],
              ),
            ),
          if (v.diseaseTolerance.isNotEmpty || noTolerant.isNotEmpty)
            InfoCard(
              title: l10n.seedDetailDiseases,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VarietyChips(variety: v.copyForChips(), catalog: catalog, crops: crops),
                  for (final n in noTolerant) ...[
                    const SizedBox(height: Spacing.sm),
                    Text(l10n.seedNoTolerantFor(n), style: theme.textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          if (v.notes != null) InfoCard(title: l10n.seedDetailNotes, body: v.notes),
          InfoCard(
            title: l10n.seedDetailSources,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in v.sources)
                  s.url != null
                      ? TextButton.icon(
                          style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
                          onPressed: () => openLink(context, Uri.parse(s.url!)),
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(s.what, textAlign: TextAlign.start),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                          child: Text('${s.what} — ${l10n.seedDocPage(s.file!, s.page ?? 0)}', style: theme.textTheme.bodySmall),
                        ),
                if (v.sources.every((s) => s.url != v.sourceUrl))
                  TextButton.icon(
                    style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
                    onPressed: () => openLink(context, Uri.parse(v.sourceUrl)),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(Uri.parse(v.sourceUrl).host),
                  ),
                const SizedBox(height: Spacing.sm),
                Text(lastChecked(l10n, v.lastVerified), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (company?.phone != null)
            FilledButton.icon(
              onPressed: () => openLink(context, telUri(company!.phone!)),
              icon: const Icon(Icons.call_outlined),
              label: Text(l10n.seedCallAgronomist),
            )
          else if (company?.agronomistContactUrl != null)
            FilledButton.icon(
              onPressed: () => openLink(context, Uri.parse(company!.agronomistContactUrl!)),
              icon: const Icon(Icons.support_agent_outlined),
              label: Text(l10n.seedContactAgronomist),
            ),
          if (company?.whereToBuyUrl != null)
            OutlinedButton.icon(
              onPressed: () => openLink(context, Uri.parse(company!.whereToBuyUrl!)),
              icon: const Icon(Icons.storefront_outlined),
              label: Text(l10n.seedWhereToBuy),
            )
          else
            InfoCard(icon: Icons.storefront_outlined, body: l10n.seedAskAgroDealer),
          InfoCard(icon: Icons.verified_outlined, body: l10n.seedCertifiedTip),
          Text(l10n.seedNotSponsored, style: theme.textTheme.bodySmall),
        ];
        return Scaffold(
          appBar: EasyFarmAppBar(title: v.name),
          body: ListView.separated(
            padding: Spacing.screen,
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
            itemBuilder: (_, i) => children[i],
          ),
        );
      },
    );
  }
}

extension on SeedVariety {
  /// Only the disease chips are wanted in the disease card.
  SeedVariety copyForChips() => SeedVariety(
        id: id,
        cropId: cropId,
        name: name,
        sourceUrl: sourceUrl,
        lastVerified: lastVerified,
        diseaseTolerance: diseaseTolerance,
      );
}
