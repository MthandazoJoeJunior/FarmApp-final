import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/crop.dart';
import '../../../data/providers.dart';
import '../../farm/farm_providers.dart';
import '../../growth/growth_providers.dart';
import '../../growth/presentation/growth_widgets.dart' show sourceList;
import '../../seeds/domain/seed_variety.dart';
import '../../seeds/seed_providers.dart';
import '../domain/crop_protection.dart';
import '../domain/health_interpretation.dart';
import '../domain/health_models.dart';
import '../health_providers.dart';
import 'health_widgets.dart';

/// Health check result. Checked crop-guide content fills the advice; the AI
/// text only fills "What we see". Always ends with the disclaimer and a way to
/// reach a human expert.
class HealthResultScreen extends ConsumerWidget {
  const HealthResultScreen({super.key, required this.scanId});

  final String scanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final district = ref.watch(activeFarmProvider).value?.district;
    final crops = ref.watch(cropCatalogProvider);
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.healthResultTitle),
      body: AsyncValueView(
        value: combineAsync(ref.watch(healthAssessmentProvider(scanId)), crops),
        builder: (context, data) {
          final (view, catalog) = data;
          if (view == null) return EmptyState(icon: Icons.search_off, title: l10n.loadError);
          final (scan, crop, a) = view;
          void findExpert() => context.go(AppRoutes.contactsFor(district, scanId: scan.id));
          Future<void> share() => shareHealthScan(ref, l10n, scan.id);
          final expert = ExpertReferralCard(onFindExpert: findExpert, onShare: share);

          final children = <Widget>[
            if (scan.photoPaths.isNotEmpty)
              SizedBox(
                height: 96,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final p in scan.photoPaths)
                      Padding(padding: const EdgeInsets.only(right: Spacing.sm), child: StoredPhoto(p, size: 96)),
                  ],
                ),
              ),
            const SizedBox(height: Spacing.md),
            ...switch (scan.state) {
              HealthScanState.queued => _queued(context, ref, l10n, crop),
              HealthScanState.failed => _failed(context, ref, l10n, crop, scan.failure),
              HealthScanState.done => _done(context, ref, l10n, scan, crop, a, catalog, expert),
            },
            if (scan.state != HealthScanState.done || a.level == HealthLevel.notPlant || !a.expertFirst) ...[
              const SizedBox(height: Spacing.md),
              expert,
            ],
            const SizedBox(height: Spacing.md),
            DisclaimerBanner(message: l10n.healthDisclaimer),
            if (scan.state == HealthScanState.done && a.level != HealthLevel.notPlant) ...[
              const SizedBox(height: Spacing.md),
              _FeedbackCard(scan: scan),
            ],
          ];
          return ListView(padding: Spacing.screen, children: children);
        },
      ),
    );
  }

  List<Widget> _queued(BuildContext context, WidgetRef ref, AppLocalizations l10n, Crop crop) => [
        InfoCard(
          key: const Key('healthQueued'),
          icon: Icons.cloud_off_outlined,
          title: l10n.healthQueuedTitle,
          body: l10n.healthQueuedBody,
          footer: Wrap(spacing: Spacing.sm, runSpacing: Spacing.sm, children: [
            OutlinedButton.icon(
              onPressed: () => ref.read(healthProvider.notifier).flushQueue(force: true),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.healthTryNow),
            ),
            FilledButton.icon(
              key: const Key('openSymptomChecker'),
              onPressed: () => context.push(AppRoutes.symptomChecker(crop.id)),
              icon: const Icon(Icons.checklist),
              label: Text(l10n.symptomCheckerButton),
            ),
          ]),
        ),
      ];

  List<Widget> _failed(BuildContext context, WidgetRef ref, AppLocalizations l10n, Crop crop, String? reason) => [
        InfoCard(
          icon: Icons.error_outline,
          title: l10n.healthFailedTitle,
          body: reason ?? l10n.healthFailedBody,
          footer: FilledButton.icon(
            onPressed: () => context.push(AppRoutes.symptomChecker(crop.id)),
            icon: const Icon(Icons.checklist),
            label: Text(l10n.symptomCheckerButton),
          ),
        ),
      ];

  List<Widget> _done(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    HealthScan scan,
    Crop crop,
    HealthAssessment a,
    CropCatalog catalog,
    Widget expert,
  ) {
    final theme = Theme.of(context);
    final d = scan.diagnosis!;
    if (a.level == HealthLevel.notPlant) {
      return [
        if (d.demo) _DemoBanner(text: l10n.healthDemo),
        InfoCard(
          key: const Key('notPlant'),
          icon: Icons.image_not_supported_outlined,
          title: l10n.healthNotPlantTitle,
          body: l10n.healthNotPlantBody,
          footer: FilledButton.icon(
            onPressed: () => context.pushReplacement(AppRoutes.healthCheck(plantingId: scan.plantingId, cropId: crop.id)),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(l10n.healthRetake),
          ),
        ),
      ];
    }
    final top = a.top;
    final disease = top?.disease;
    final growth = ref.watch(growthProvider).value;
    final planting = scan.plantingId == null ? null : growth?.planting(scan.plantingId!);

    return [
      if (d.demo) _DemoBanner(text: l10n.healthDemo),
      Card(
        key: const Key('healthHeadline'),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HealthLevelChip(a.level),
              const SizedBox(height: Spacing.sm),
              Text(healthHeadline(l10n, crop, a), style: theme.textTheme.titleLarge),
              if (top != null && a.level != HealthLevel.healthy) ...[
                const SizedBox(height: Spacing.xs),
                Text(l10n.healthConfidence(confidenceWord(l10n, top.confidence)), key: const Key('confidenceWord')),
              ],
              if (!a.cropMatches) ...[
                const SizedBox(height: Spacing.sm),
                Text(l10n.healthCropMismatch(crop.name.toLowerCase()), style: TextStyle(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      if (a.expertFirst) ...[const SizedBox(height: Spacing.md), expert],
      if (a.questions.isNotEmpty) ...[
        const SizedBox(height: Spacing.md),
        _QuestionsCard(scan: scan, crop: crop, questions: a.questions),
      ],
      if (top != null && !top.mapped && !top.isUnknown) ...[
        const SizedBox(height: Spacing.md),
        InfoCard(key: const Key('unmapped'), icon: Icons.help_outline, title: issueName(l10n, top), body: l10n.healthUnmappedBody),
      ],
      if (disease != null) ...[
        const SizedBox(height: Spacing.md),
        _AdviceCard(scan: scan, crop: crop, issue: top!, disease: disease, catalog: catalog),
      ],
      if (a.ranked.length > 1) ...[
        SectionHeader(title: l10n.healthOthers),
        for (final r in a.ranked.skip(1).take(2))
          Text('• ${l10n.healthOtherLine(issueName(l10n, r), confidenceWord(l10n, r.confidence).toLowerCase())}'),
      ],
      if (planting != null && scan.plantPhotoIndex != null) ...[
        const SizedBox(height: Spacing.md),
        OutlinedButton.icon(
          key: const Key('measureFromHealth'),
          onPressed: () async {
            final bytes = await ref.read(photoStoreProvider).read(scan.photoPaths[scan.plantPhotoIndex!]);
            if (bytes == null || !context.mounted) return;
            final prepared = await ref.read(photoPreparerProvider)(bytes);
            if (prepared == null || !context.mounted) return;
            context.push(AppRoutes.measure(planting.id), extra: prepared);
          },
          icon: const Icon(Icons.straighten),
          label: Text(l10n.measureWithPlantPhoto),
        ),
      ],
    ];
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('demoBanner'),
      margin: const EdgeInsets.only(bottom: Spacing.md),
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: TextStyle(color: scheme.onErrorContainer)),
    );
  }
}

class _QuestionsCard extends ConsumerWidget {
  const _QuestionsCard({required this.scan, required this.crop, required this.questions});

  final HealthScan scan;
  final Crop crop;
  final List<FollowUpQuestion> questions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('followUps'),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.healthQuestionsTitle, style: theme.textTheme.titleMedium),
            Text(l10n.healthQuestionsBody),
            for (final q in questions) ...[
              const Divider(height: Spacing.xl),
              Text(q.question, key: Key('question_${q.id}'), style: theme.textTheme.titleSmall),
              if (q.help != null) ...[const SizedBox(height: Spacing.xs), Text(q.help!, style: theme.textTheme.bodySmall)],
              if (q.picture == null ? null : crop.problem(q.picture!) case final pic? when pic.image != null) ...[
                const SizedBox(height: Spacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(pic.image!.asset, height: 120, fit: BoxFit.cover, semanticLabel: pic.image!.caption),
                ),
                Text(l10n.healthExample(pic.name), style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: Spacing.sm),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      key: Key('answer_${q.id}_yes'),
                      onPressed: () => ref.read(healthProvider.notifier).answerFollowUp(scan.id, q.id, true),
                      child: Text(l10n.yes),
                    ),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: FilledButton.tonal(
                      key: Key('answer_${q.id}_no'),
                      onPressed: () => ref.read(healthProvider.notifier).answerFollowUp(scan.id, q.id, false),
                      child: Text(l10n.no),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What we see (AI) / Why / What to do now / Prevent (checked crops.json), plus
/// chemical options from the Farmers Guide with safety rules and no doses.
class _AdviceCard extends ConsumerWidget {
  const _AdviceCard({required this.scan, required this.crop, required this.issue, required this.disease, required this.catalog});

  final HealthScan scan;
  final Crop crop;
  final RankedIssue issue;
  final Disease disease;
  final CropCatalog catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final protection = ref.watch(cropProtectionProvider).value;
    final options = protection?.forProblem(crop.id, disease.id, partOf: disease.partOf) ?? const <ProtectionOption>[];
    final seeds = ref.watch(seedCatalogProvider).value;
    final tolerant = [
      for (final v in seeds?.forCrop(crop.id) ?? const <SeedVariety>[])
        if (v.active)
          if (v.diseaseTolerance[disease.id] ?? (disease.partOf == null ? null : v.diseaseTolerance[disease.partOf!]) case final level?)
            '${v.name} (${level == DiseaseLevel.tolerant ? 'T' : 'MT'})',
    ];
    final seen = [?issue.issue.visibleSigns, ?issue.issue.explanationPlain].join(' ');

    Widget section(String title, List<String?> parts, {Key? key}) {
      final text = parts.whereType<String>().where((s) => s.trim().isNotEmpty).join('\n\n');
      if (text.isEmpty) return const SizedBox.shrink();
      return Padding(
        key: key,
        padding: const EdgeInsets.only(top: Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(title, style: theme.textTheme.titleMedium)),
            const SizedBox(height: Spacing.xs),
            Text(text),
          ],
        ),
      );
    }

    return Card(
      key: Key('advice_${disease.id}'),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(disease.name, style: theme.textTheme.titleLarge),
            section(l10n.healthWhatWeSee, [seen.isEmpty ? disease.symptoms : seen], key: const Key('whatWeSee')),
            section(l10n.healthWhy, [disease.cause], key: const Key('whyItHappens')),
            section(l10n.healthDoNow, [
              disease.actionNow ?? disease.treatment,
              if (disease.threshold != null) '${l10n.diseaseThreshold}: ${disease.threshold}',
              if (disease.noCure) l10n.diseaseNoCure,
            ], key: const Key('whatToDoNow')),
            if (options.isNotEmpty) ...[
              const SizedBox(height: Spacing.md),
              Container(
                key: const Key('sprayAdvice'),
                padding: const EdgeInsets.all(Spacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.healthSprayTitle, style: theme.textTheme.titleSmall),
                    const SizedBox(height: Spacing.xs),
                    Text(l10n.healthSprayIntro),
                    for (final o in options) ...[
                      const SizedBox(height: Spacing.xs),
                      Text('• ${o.activeIngredient}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (o.timingNote != null) Text('  ${o.timingNote}'),
                      if (o.visibleTradeNames.isNotEmpty) Text('  ${l10n.healthTradeNames(o.visibleTradeNames.join(', '))}'),
                      if (o.harvestIntervalDays != null) Text('  ${l10n.healthHarvestInterval(o.harvestIntervalDays!)}'),
                    ],
                    const SizedBox(height: Spacing.sm),
                    for (final r in protection!.safetyRules)
                      Padding(
                        padding: const EdgeInsets.only(top: Spacing.xs),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.check_circle_outline, size: 18, color: theme.colorScheme.primary),
                            const SizedBox(width: Spacing.sm),
                            Expanded(child: Text(r)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            section(l10n.healthPrevent, [
              disease.prevention,
              if (tolerant.isNotEmpty) l10n.healthTolerant(tolerant.join(', ')),
            ], key: const Key('preventNextSeason')),
            const SizedBox(height: Spacing.md),
            Text(
              [
                l10n.causeSources(sourceList(catalog, [...disease.allSources, for (final o in options) _ref(o)])),
                if (disease.needsReview) l10n.ruleReviewNote,
              ].join('\n'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  static SourceRef _ref(ProtectionOption o) => SourceRef(file: o.sourceFile, page: o.sourcePage);
}

class _FeedbackCard extends ConsumerStatefulWidget {
  const _FeedbackCard({required this.scan});

  final HealthScan scan;

  @override
  ConsumerState<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends ConsumerState<_FeedbackCard> {
  FeedbackVerdict? _verdict;
  final _expert = TextEditingController();
  var _keepPhotos = false;

  @override
  void dispose() {
    _expert.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (widget.scan.feedback != null) {
      return InfoCard(key: const Key('feedbackThanks'), icon: Icons.favorite_outline, body: l10n.feedbackThanks);
    }
    Widget option(FeedbackVerdict v, String label) => RadioListTile<FeedbackVerdict>(
          key: Key('feedback_${v.name}'),
          contentPadding: EdgeInsets.zero,
          value: v,
          title: Text(label),
        );
    return Card(
      key: const Key('feedbackCard'),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.feedbackTitle, style: theme.textTheme.titleMedium),
            RadioGroup<FeedbackVerdict>(
              groupValue: _verdict,
              onChanged: (v) => setState(() => _verdict = v),
              child: Column(children: [
                option(FeedbackVerdict.right, l10n.feedbackRight),
                option(FeedbackVerdict.wrong, l10n.feedbackWrong),
                option(FeedbackVerdict.expertSaid, l10n.feedbackExpert),
              ]),
            ),
            if (_verdict == FeedbackVerdict.expertSaid)
              TextField(
                key: const Key('feedbackExpertText'),
                controller: _expert,
                decoration: InputDecoration(labelText: l10n.feedbackExpertHint),
              ),
            CheckboxListTile(
              key: const Key('feedbackConsent'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _keepPhotos,
              onChanged: (v) => setState(() => _keepPhotos = v ?? false),
              title: Text(l10n.feedbackConsent),
            ),
            FilledButton(
              key: const Key('sendFeedback'),
              onPressed: _verdict == null
                  ? null
                  : () => ref.read(healthProvider.notifier).giveFeedback(
                        widget.scan.id,
                        HealthFeedback(
                          verdict: _verdict!,
                          at: ref.read(clockProvider)(),
                          expertLabel: _verdict == FeedbackVerdict.expertSaid ? _expert.text.trim() : null,
                          keepPhotos: _keepPhotos,
                        ),
                      ),
              child: Text(l10n.feedbackSend),
            ),
          ],
        ),
      ),
    );
  }
}
