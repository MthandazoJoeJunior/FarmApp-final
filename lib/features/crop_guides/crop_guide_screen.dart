import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/theme/spacing.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/settings/app_settings.dart';
import '../../core/utils/launch.dart';
import '../../core/widgets/common.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import '../seeds/presentation/seed_varieties_section.dart';
import '../weather/presentation/planting_status_card.dart';
import 'widgets/calculators.dart';

/// Where an old guide section goes on the "How to grow" tab.
enum GrowCard { plant, soil, care, harvest, tips, diseases, varieties }

GrowCard cardForSection(String title) => switch (title.toLowerCase()) {
  'fertilization' => GrowCard.soil,
  'weed control' || 'pests control' => GrowCard.care,
  'disease control' => GrowCard.diseases,
  'seed types' || 'seed type' => GrowCard.varieties,
  'general tips' => GrowCard.tips,
  _ => GrowCard.plant, // Planting Dates, Climatic Requirements
};

/// Crop guide with three tabs: How to grow, Diseases, Seed varieties.
/// Each tab ends with the sources it used.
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
        // Placeholder text from the old app is never shown.
        List<GuideSection> sections(GrowCard card) => [
          for (final s in guide.visibleSections)
            if (cardForSection(s.title) == card) s,
        ];
        final tabs = [l10n.tabGrow, l10n.tabDiseases, l10n.tabVarieties];

        return DefaultTabController(
          length: tabs.length,
          child: Scaffold(
            appBar: EasyFarmAppBar(
              title: l10n.cropGuideTitle(guide.title),
              bottom: TabBar(
                tabAlignment: TabAlignment.fill,
                tabs: [for (final t in tabs) Tab(text: t)],
              ),
            ),
            body: TabBarView(
              children: [
                _GrowTab(crop: crop, guide: guide, sections: sections, sources: crops.sources),
                _DiseasesTab(crop: crop, legacy: sections(GrowCard.diseases), sources: crops.sources),
                _TabList(
                  children: [
                    SeedVarietiesSection(cropId: crop.id),
                    for (final s in sections(GrowCard.varieties)) _SummaryCard(title: s.title, paragraphs: [s.body]),
                    _SourcesCard(
                      lines: [
                        l10n.seedSourcesNote,
                        if (sections(GrowCard.varieties).isNotEmpty) l10n.sourceEasyFarmGuide,
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A scrolling tab body with even spacing and the disclaimer at the end.
class _TabList extends StatelessWidget {
  const _TabList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final items = [...children, DisclaimerBanner(onTalkToExpert: () => context.go(AppRoutes.contacts))];
    return ListView.separated(
      padding: Spacing.screen,
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
      itemBuilder: (_, i) => items[i],
    );
  }
}

class _GrowTab extends StatelessWidget {
  const _GrowTab({required this.crop, required this.guide, required this.sections, required this.sources});

  final Crop crop;
  final CropGuide guide;
  final List<GuideSection> Function(GrowCard) sections;
  final Map<String, String> sources;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final a = crop.agronomy;
    final cards = <(GrowCard, String, IconData, List<AgronomyFact>)>[
      (
        GrowCard.plant,
        l10n.cardWhenToPlant,
        Icons.event_outlined,
        [
          ...a.plantingWindow,
          ...a.plantingRainRule,
          ...a.waterNeedMm,
          ...a.spacingCm,
          ...a.seedRateKgHa,
          ...a.targetPopulationPerHa,
        ],
      ),
      (
        GrowCard.soil,
        l10n.cardSoilFertiliser,
        Icons.landscape_outlined,
        [...a.soilPhRange, ...a.basalFertilizer, ...a.topDressing],
      ),
      (
        GrowCard.care,
        l10n.cardWeedsCare,
        Icons.grass_outlined,
        [...a.weedFreePeriod, ...a.criticalStages, ...a.scoutingCalendar],
      ),
      (GrowCard.harvest, l10n.cardHarvest, Icons.agriculture_outlined, a.harvestAndStorage),
      (GrowCard.tips, l10n.cardGoodToKnow, Icons.lightbulb_outline, const []),
    ];

    final usedFacts = <AgronomyFact>[];
    var usedLegacy = false;
    final summaryCards = <Widget>[];
    for (final (card, title, icon, facts) in cards) {
      final legacy = sections(card);
      if (legacy.isEmpty && facts.isEmpty) continue;
      usedFacts.addAll(facts);
      usedLegacy |= legacy.isNotEmpty;
      summaryCards.add(
        _SummaryCard(
          title: title,
          icon: icon,
          paragraphs: [for (final s in legacy) s.body],
          bullets: [for (final f in facts) f.needsAgronomistReview ? '${f.text} *' : f.text],
          footer: card == GrowCard.soil
              ? TextButton.icon(
                  onPressed: () => context.push(AppRoutes.soilAndLime),
                  icon: const Icon(Icons.chevron_right),
                  label: Text(l10n.soilAndLimeOpen),
                )
              : null,
        ),
      );
    }

    return _TabList(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 7,
            child: Image.asset(guide.image, fit: BoxFit.cover),
          ),
        ),
        PlantingStatusCard(cropId: crop.id),
        if (summaryCards.isEmpty) InfoCard(icon: Icons.info_outline, body: l10n.growNoInfo),
        ...summaryCards,
        SectionHeader(title: l10n.calculatorsTitle),
        const PopulationCalculator(),
        const FertilizerCalculator(),
        const KnapsackCalculator(),
        if (crop.id == 'maize') const MaizeYieldCalculator(),
        _SourcesCard(
          lines: [
            ...sourceLines(l10n, [for (final f in usedFacts) f.source], sources),
            if (usedLegacy) l10n.sourceEasyFarmGuide,
            if (usedFacts.any((f) => f.needsAgronomistReview)) l10n.sourceReviewNote,
          ],
        ),
      ],
    );
  }
}

/// "Seed Co Farmers Guide – Grain Crops, page 32, 33" lines, one per document.
List<String> sourceLines(AppLocalizations l10n, Iterable<SourceRef?> refs, Map<String, String> titles) {
  final pages = <String, Set<int>>{};
  for (final r in refs) {
    if (r != null) pages.putIfAbsent(r.file, () => <int>{}).add(r.page);
  }
  return [
    for (final e in pages.entries) l10n.sourcePages(titles[e.key] ?? e.key, (e.value.toList()..sort()).join(', ')),
  ];
}

/// A short summary: original guide text, then bullet points from the Seed Co guides.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    this.icon,
    this.paragraphs = const [],
    this.bullets = const [],
    this.footer,
  });

  final String title;
  final IconData? icon;
  final List<String> paragraphs;
  final List<String> bullets;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InfoCard(
      icon: icon,
      title: title,
      footer: footer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // With Seed Co bullets, the older guide text is folded away to avoid repeating it.
          if (bullets.isEmpty)
            for (final p in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: Text(p, style: theme.textTheme.bodyMedium),
              ),
          for (final b in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: Spacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 9, right: Spacing.sm),
                    child: Icon(Icons.circle, size: 6, color: theme.colorScheme.primary),
                  ),
                  Expanded(child: Text(b, style: theme.textTheme.bodyMedium)),
                ],
              ),
            ),
          if (bullets.isNotEmpty && paragraphs.isNotEmpty)
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: Spacing.sm),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text(
                  AppLocalizations.of(context).moreFromGuide,
                  style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                ),
                children: [
                  for (final p in paragraphs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Spacing.sm),
                      child: Text(p, style: theme.textTheme.bodyMedium),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SourcesCard extends StatelessWidget {
  const _SourcesCard({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (lines.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('tabSources'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppLocalizations.of(context).sourcesTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: Spacing.xs),
        for (final l in lines) Text(l, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// One sourced fact with its document and page (used on the Soil and lime page).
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
    final usedLegacy = crop.diseases.isEmpty && legacy.isNotEmpty;
    final hasPhotos = crop.diseases.any((d) => d.image != null);
    final problems = crop.problems;
    final kinds = [
      for (final k in ProblemKind.values)
        if (problems.any((d) => d.kind == k)) k,
    ];
    return _TabList(
      children: [
        if (crop.diseases.isEmpty && legacy.isEmpty)
          EmptyState(icon: Icons.healing_outlined, title: l10n.noDiseaseInfo),
        for (final kind in kinds) ...[
          if (kinds.length > 1)
            SectionHeader(
              title: switch (kind) {
                ProblemKind.disease => l10n.kindDiseases,
                ProblemKind.pest => l10n.kindPests,
                ProblemKind.deficiency => l10n.kindDeficiencies,
                ProblemKind.disorder => l10n.kindDisorders,
              },
            ),
          for (final d in problems.where((d) => d.kind == kind)) DiseaseCard(disease: d),
        ],
        // The original guide text is kept when there are no structured entries.
        if (usedLegacy)
          for (final s in legacy) _SummaryCard(title: s.title, paragraphs: [s.body]),
        _SourcesCard(
          lines: [
            ...sourceLines(l10n, [for (final d in crop.diseases) ...d.allSources], sources),
            if (crop.diseases.any((d) => d.source == null) || usedLegacy) l10n.sourceEasyFarmGuide,
            if (hasPhotos) l10n.diseasePhotosSource,
            if (problems.any((d) => d.needsReview)) l10n.sourceReviewNote,
          ],
        ),
      ],
    );
  }
}

/// One library entry: photo with credit, cause, signs, treatment, prevention.
class DiseaseCard extends StatelessWidget {
  const DiseaseCard({super.key, required this.disease});

  final Disease disease;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = disease;
    return Card(
      key: Key('disease_${d.id}'),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (d.image case final img?) ...[
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.asset(img.asset, fit: BoxFit.cover, semanticLabel: img.caption),
            ),
            InkWell(
              onTap: () => openLink(context, Uri.parse(img.sourceUrl)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.sm, Spacing.lg, 0),
                child: Text(
                  '${img.caption}. ${l10n.diseasePhotoCredit(img.author, img.license)}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.needsReview ? '${d.name} *' : d.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: Spacing.sm),
                for (final (label, text) in [
                  (l10n.diseaseCause, d.cause),
                  (l10n.diseaseSymptoms, d.symptoms),
                  (l10n.diseaseTreatment, d.treatment),
                  (l10n.diseaseThreshold, d.threshold),
                  (l10n.diseasePrevention, d.prevention),
                  (l10n.diseaseNoCureLabel, d.noCure ? l10n.diseaseNoCure : null),
                ])
                  if (text != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Spacing.sm),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$label: ',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            TextSpan(text: text),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
