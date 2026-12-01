import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../chat/chat_context.dart';
import '../../farm/farm_providers.dart';
import '../domain/growth_rules.dart';
import '../growth_providers.dart';
import 'growth_widgets.dart';

/// Up to 3 likely causes with what to do now and next season, then a way to
/// reach a human expert and the chat.
class CausesScreen extends ConsumerWidget {
  const CausesScreen({super.key, required this.scanId});

  final String scanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final deps = ref.watch(growthDepsProvider);
    final causes = ref.watch(scanDiagnosisProvider(scanId));
    final district = ref.watch(activeFarmProvider).value?.district;
    return Scaffold(
      appBar: EasyFarmAppBar(title: l10n.causesTitle),
      body: AsyncValueView(
        value: combineAsync(deps, causes),
        builder: (context, data) {
          final (d, list) = data;
          final scan = d.growth.scan(scanId);
          final planting = scan == null ? null : d.growth.planting(scan.plantingId);
          if (scan == null || planting == null) return EmptyState(icon: Icons.search_off, title: l10n.loadError);
          final cropName = d.cropName(planting.cropId);

          void openLink(CauseLink link) => switch (link) {
                CauseLink.guide => context.go(AppRoutes.crop(planting.cropId)),
                CauseLink.healthCheck => context.push(AppRoutes.healthCheck(plantingId: planting.id)),
                CauseLink.soilLime => context.go(AppRoutes.soilAndLime),
                CauseLink.weather => context.push(AppRoutes.weather),
              };

          String linkLabel(CauseLink link) => switch (link) {
                CauseLink.guide => l10n.linkGuide(cropName),
                CauseLink.healthCheck => l10n.linkHealthCheck,
                CauseLink.soilLime => l10n.linkSoilLime,
                CauseLink.weather => l10n.linkWeather,
              };

          return ListView(
            padding: Spacing.screen,
            children: [
              Text(l10n.causesIntro, style: theme.textTheme.bodyMedium),
              const SizedBox(height: Spacing.md),
              if (list.isEmpty)
                InfoCard(
                  key: const Key('noCause'),
                  icon: Icons.help_outline,
                  title: l10n.noCauseTitle,
                  body: l10n.noCauseBody,
                ),
              for (final (i, c) in list.indexed) ...[
                _CauseCard(
                  key: Key('cause_${c.rule.id}'),
                  rank: i + 1,
                  diagnosis: c,
                  sources: sourceList(d.crops, c.rule.sources),
                  links: [
                    for (final link in c.rule.links)
                      OutlinedButton(onPressed: () => openLink(link), child: Text(linkLabel(link))),
                  ],
                ),
                const SizedBox(height: Spacing.md),
              ],
              const SizedBox(height: Spacing.sm),
              const DisclaimerBanner(),
              const SizedBox(height: Spacing.lg),
              FilledButton.icon(
                key: const Key('contactAgritex'),
                onPressed: () => context.go(AppRoutes.contactsFor(district)),
                icon: const Icon(Icons.support_agent_outlined),
                label: Text(l10n.stillUnsure),
              ),
              const SizedBox(height: Spacing.md),
              OutlinedButton.icon(
                key: const Key('askChat'),
                onPressed: () {
                  ref.read(chatContextProvider.notifier).set(ChatContext(
                        title: l10n.chatContextTitle,
                        summary: [
                          l10n.chatContextScan(cropName, planting.fieldName, longDate.format(scan.date),
                              statusLabel(l10n, scan.status)),
                          l10n.resultAverage(cm(scan.averageCm), scan.plants.length),
                          if (scan.expectedMinCm != null && scan.day != null)
                            l10n.resultExpected(scan.day!, cm(scan.expectedMinCm!), cm(scan.expectedMaxCm!)),
                          for (final c in list) '• ${c.rule.cause}',
                        ].join('\n'),
                        scanId: scan.id,
                      ));
                  context.go(AppRoutes.chat);
                },
                icon: const Icon(Icons.forum_outlined),
                label: Text(l10n.askChat),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CauseCard extends StatelessWidget {
  const _CauseCard({super.key, required this.rank, required this.diagnosis, required this.sources, required this.links});

  final int rank;
  final Diagnosis diagnosis;
  final String sources;
  final List<Widget> links;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (status, urgency) = switch (diagnosis.rule.urgency) {
      Urgency.now => (CropStatus.actNow, l10n.urgencyNow),
      Urgency.soon => (CropStatus.watch, l10n.urgencySoon),
      Urgency.nextSeason => (CropStatus.good, l10n.urgencyNextSeason),
    };
    Widget part(String title, String body) => Padding(
          padding: const EdgeInsets.only(top: Spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: Spacing.xs),
              Text(body, style: theme.textTheme.bodyMedium),
            ],
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 14, child: Text('$rank')),
                const SizedBox(width: Spacing.md),
                Expanded(child: Text(diagnosis.rule.cause, style: theme.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: Spacing.sm),
            StatusChip(status: status, label: urgency),
            part(l10n.whyWeThink, diagnosis.why),
            part(l10n.whatToDoNow, diagnosis.doNow),
            part(l10n.nextSeasonTitle, diagnosis.nextSeason),
            if (links.isNotEmpty) ...[
              const SizedBox(height: Spacing.md),
              Wrap(spacing: Spacing.sm, runSpacing: Spacing.sm, children: links),
            ],
            const SizedBox(height: Spacing.md),
            Text(
              [l10n.causeSources(sources), if (diagnosis.rule.needsReview) l10n.ruleReviewNote].join('\n'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

