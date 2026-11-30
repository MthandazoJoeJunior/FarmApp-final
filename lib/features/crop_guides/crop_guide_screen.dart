import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/widgets/common.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import '../weather/presentation/planting_status_card.dart';
import 'widgets/calculators.dart';

/// Which tab an old guide section belongs to.
enum GuideTab { planting, fertilizer, weeds, diseases, varieties }

GuideTab tabForSection(String title) => switch (title.toLowerCase()) {
      'fertilization' => GuideTab.fertilizer,
      'weed control' || 'pests control' => GuideTab.weeds,
      'disease control' => GuideTab.diseases,
      'seed types' || 'seed type' => GuideTab.varieties,
      _ => GuideTab.planting,
    };

/// Crop guide with tabs. Uses the guide for the chosen region if there is
/// one, otherwise the general guide.
class CropGuideScreen extends ConsumerWidget {
  const CropGuideScreen({super.key, required this.cropId});

  final String cropId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final regionId = ref.watch(appSettingsProvider.select((s) => s.regionId));
    final data = combineAsync(ref.watch(cropCatalogProvider), ref.watch(regionCatalogProvider));

    return AsyncValueView<(CropCatalog, RegionCatalog)>(
      value: data,
      onRetry: () => ref.invalidate(cropCatalogProvider),
      builder: (context, value) {
        final (crops, regions) = value;
        final crop = crops.byId(cropId);
        if (crop == null) {
          return Scaffold(
            appBar: EasyFarmAppBar(title: l10n.cropsTitle),
            body: ErrorState(message: l10n.loadError),
          );
        }
        final region = regionId == null ? null : regions.byId(regionId);
        final guide = crop.guideFor(region?.guideKey);
        List<GuideSection> sections(GuideTab tab) =>
            [for (final s in guide.sections) if (tabForSection(s.title) == tab) s];
        final tabs = [
          l10n.tabPlanting,
          l10n.tabFertilizer,
          l10n.tabWeeds,
          l10n.tabDiseases,
          l10n.tabVarieties,
        ];

        return DefaultTabController(
          length: tabs.length,
          child: Scaffold(
            appBar: EasyFarmAppBar(
              title: l10n.cropGuideTitle(guide.title),
              bottom: TabBar(isScrollable: true, tabs: [for (final t in tabs) Tab(text: t)]),
            ),
            body: TabBarView(
              children: [
                _GuideTabView(
                  sections: sections(GuideTab.planting),
                  facts: [
                    ...crop.agronomy.plantingWindow,
                    ...crop.agronomy.plantingRainRule,
                    ...crop.agronomy.spacingCm,
                    ...crop.agronomy.seedRateKgHa,
                    ...crop.agronomy.targetPopulationPerHa,
                    ...crop.agronomy.criticalStages,
                    ...crop.agronomy.harvestAndStorage,
                  ],
                  sources: crops.sources,
                  header: Column(
                    children: [
                      _CropHeader(image: guide.image),
                      const SizedBox(height: Spacing.md),
                      PlantingStatusCard(cropId: crop.id),
                    ],
                  ),
                  extra: [
                    const PopulationCalculator(),
                    if (crop.id == 'maize') const MaizeYieldCalculator(),
                  ],
                ),
                _GuideTabView(
                  sections: sections(GuideTab.fertilizer),
                  facts: [
                    ...crop.agronomy.soilPhRange,
                    ...crop.agronomy.waterNeedMm,
                    ...crop.agronomy.basalFertilizer,
                    ...crop.agronomy.topDressing,
                  ],
                  sources: crops.sources,
                  extra: [
                    InfoCard(
                      icon: Icons.landscape_outlined,
                      title: l10n.soilAndLimeOpen,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(AppRoutes.soilAndLime),
                    ),
                    const FertilizerCalculator(),
                  ],
                ),
                _GuideTabView(
                  sections: sections(GuideTab.weeds),
                  facts: [...crop.agronomy.weedFreePeriod, ...crop.agronomy.scoutingCalendar],
                  sources: crops.sources,
                  extra: const [KnapsackCalculator()],
                ),
                _DiseasesTab(crop: crop, legacy: sections(GuideTab.diseases), sources: crops.sources),
                _GuideTabView(
                  sections: sections(GuideTab.varieties),
                  facts: crop.varieties,
                  sources: crops.sources,
                  header: InfoCard(
                    icon: Icons.inventory_2_outlined,
                    title: l10n.comingSoon,
                    body: l10n.seedCatalogueComingSoon,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CropHeader extends StatelessWidget {
  const _CropHeader({required this.image});

  final String image;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(aspectRatio: 16 / 7, child: Image.asset(image, fit: BoxFit.cover)),
    );
  }
}

/// A tab: original guide text, then sourced facts, then tools, then the disclaimer.
class _GuideTabView extends StatelessWidget {
  const _GuideTabView({
    required this.sections,
    required this.facts,
    required this.sources,
    this.header,
    this.extra = const [],
  });

  final List<GuideSection> sections;
  final List<AgronomyFact> facts;
  final Map<String, String> sources;
  final Widget? header;
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final children = <Widget>[
      ?header,
      for (final s in sections) InfoCard(title: s.title, body: s.body),
      if (facts.isNotEmpty) ...[
        SectionHeader(title: l10n.fromSeedCo),
        for (final f in facts) FactCard(fact: f, sources: sources),
      ],
      ...extra,
      DisclaimerBanner(onTalkToExpert: () => context.go(AppRoutes.contacts)),
    ];
    return ListView.separated(
      padding: Spacing.screen,
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
      itemBuilder: (_, i) => children[i],
    );
  }
}

/// One sourced fact with its document and page.
class FactCard extends StatelessWidget {
  const FactCard({super.key, required this.fact, required this.sources});

  final AgronomyFact fact;
  final Map<String, String> sources;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return InfoCard(
      body: fact.text,
      footer: Wrap(
        spacing: Spacing.sm,
        runSpacing: Spacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.sourceRef(sources[fact.source.file] ?? fact.source.file, fact.source.page),
            style: theme.textTheme.bodySmall,
          ),
          if (fact.needsAgronomistReview) StatusChip(status: CropStatus.watch, label: l10n.needsReview),
        ],
      ),
    );
  }
}

class _DiseasesTab extends StatelessWidget {
  const _DiseasesTab({required this.crop, required this.legacy, required this.sources});

  final Crop crop;
  final List<GuideSection> legacy;
  final Map<String, String> sources;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final children = <Widget>[
      if (crop.diseases.isEmpty && legacy.isEmpty)
        EmptyState(icon: Icons.healing_outlined, title: l10n.noDiseaseInfo),
      for (final d in crop.diseases)
        InfoCard(
          icon: Icons.coronavirus_outlined,
          title: d.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, text) in [
                (l10n.diseaseCause, d.cause),
                (l10n.diseaseSymptoms, d.symptoms),
                (l10n.diseaseTreatment, d.treatment),
                (l10n.diseasePrevention, d.prevention),
              ])
                if (text != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Spacing.sm),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: text),
                    ])),
                  ),
              if (d.source != null)
                Text(
                  l10n.sourceRef(sources[d.source!.file] ?? d.source!.file, d.source!.page),
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      // The original guide text is kept when there are no structured entries.
      if (crop.diseases.isEmpty)
        for (final s in legacy) InfoCard(title: s.title, body: s.body),
      DisclaimerBanner(onTalkToExpert: () => context.go(AppRoutes.contacts)),
    ];
    return ListView.separated(
      padding: Spacing.screen,
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
      itemBuilder: (_, i) => children[i],
    );
  }
}
