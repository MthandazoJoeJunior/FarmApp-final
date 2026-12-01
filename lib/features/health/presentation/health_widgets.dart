import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/crop.dart';
import '../../growth/growth_providers.dart';
import '../../growth/presentation/growth_widgets.dart' show longDate;
import '../domain/health_interpretation.dart';
import '../domain/health_models.dart';
import '../health_providers.dart';

String confidenceWord(AppLocalizations l10n, Confidence c) => switch (c) {
      Confidence.likely => l10n.confidenceLikely,
      Confidence.possible => l10n.confidencePossible,
      Confidence.unsure => l10n.confidenceUnsure,
    };

/// Name shown for a ranked problem: the checked library name, or "Possible <label>".
String issueName(AppLocalizations l10n, RankedIssue r) => r.disease?.name ?? l10n.healthPossibleLabel(r.issue.label);

/// The one-sentence summary at the top of the result.
String healthHeadline(AppLocalizations l10n, Crop crop, HealthAssessment a) {
  final cropName = crop.name.toLowerCase();
  final top = a.top;
  return switch (a.level) {
    HealthLevel.notPlant => l10n.healthNotPlantTitle,
    HealthLevel.healthy => l10n.healthHeadlineHealthy(cropName),
    _ when top == null || top.isUnknown => l10n.healthHeadlineUnsure(cropName),
    _ when !top.mapped => l10n.healthPossibleLabel(top.issue.label),
    _ => switch (top.confidence) {
        Confidence.likely => l10n.healthHeadlineLikely(cropName, top.disease!.name.toLowerCase()),
        Confidence.possible => l10n.healthHeadlinePossible(cropName, top.disease!.name.toLowerCase()),
        Confidence.unsure => l10n.healthHeadlineUnsure(cropName),
      },
  };
}

/// Healthy / Watch / Act now: always words plus colour.
class HealthLevelChip extends StatelessWidget {
  const HealthLevelChip(this.level, {super.key});

  final HealthLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (level) {
      HealthLevel.healthy => StatusChip(status: CropStatus.good, label: l10n.healthStatusHealthy),
      HealthLevel.actNow => const StatusChip(status: CropStatus.actNow),
      _ => const StatusChip(status: CropStatus.watch),
    };
  }
}

/// Chip for a scan in a list, including waiting/failed scans.
class HealthScanChip extends ConsumerWidget {
  const HealthScanChip(this.scan, {super.key});

  final HealthScan scan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (scan.state) {
      HealthScanState.queued => StatusChip(status: CropStatus.watch, label: l10n.healthStateQueued),
      HealthScanState.failed => StatusChip(status: CropStatus.watch, label: l10n.healthStateFailed),
      HealthScanState.done => switch (ref.watch(healthAssessmentProvider(scan.id)).value) {
          (_, _, final a) => HealthLevelChip(a.level),
          null => const SizedBox.shrink(),
        },
    };
  }
}

/// A stored photo, read from the phone.
class StoredPhoto extends ConsumerWidget {
  const StoredPhoto(this.path, {super.key, this.size = 56, this.fit = BoxFit.cover});

  final String path;
  final double? size;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Uint8List?>(
      future: ref.watch(photoStoreProvider).read(path),
      builder: (context, snap) {
        final bytes = snap.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: size,
            height: size,
            child: bytes == null
                ? ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest)
                : Image.memory(bytes, fit: fit, gaplessPlayback: true),
          ),
        );
      },
    );
  }
}

/// History row: thumbnail, crop, date, status.
class HealthScanTile extends ConsumerWidget {
  const HealthScanTile({super.key, required this.scan, required this.cropName, required this.onTap});

  final HealthScan scan;
  final String cropName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ListTile(
        key: Key('healthScan_${scan.id}'),
        leading: scan.photoPaths.isEmpty ? const Icon(Icons.healing_outlined) : StoredPhoto(scan.photoPaths.first),
        title: Text(cropName),
        subtitle: Text(longDate.format(scan.date)),
        trailing: HealthScanChip(scan),
        onTap: onTap,
      ),
    );
  }
}

/// "Talk to an expert" with a way to find one and to share the scan.
class ExpertReferralCard extends StatelessWidget {
  const ExpertReferralCard({super.key, required this.onFindExpert, this.onShare});

  final VoidCallback onFindExpert;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InfoCard(
      key: const Key('expertCard'),
      icon: Icons.support_agent_outlined,
      title: l10n.expertCardTitle,
      body: l10n.expertCardBody,
      footer: Wrap(
        spacing: Spacing.sm,
        runSpacing: Spacing.sm,
        children: [
          FilledButton.icon(
            key: const Key('findExpert'),
            onPressed: onFindExpert,
            icon: const Icon(Icons.call_outlined),
            label: Text(l10n.findExpert),
          ),
          if (onShare != null)
            OutlinedButton.icon(
              key: const Key('shareScan'),
              onPressed: onShare,
              icon: const Icon(Icons.share_outlined),
              label: Text(l10n.shareScan),
            ),
        ],
      ),
    );
  }
}

/// The short report a farmer sends to an expert (WhatsApp etc.).
String healthReport({
  required AppLocalizations l10n,
  required HealthScan scan,
  required Crop crop,
  required HealthAssessment assessment,
  String? fieldName,
  String? plantedOn,
}) {
  final lines = <String>[
    l10n.shareReportTitle,
    '${crop.name} – ${longDate.format(scan.date)}',
    ?fieldName,
    ?plantedOn,
    ?scan.growthStage,
    ?scan.weatherSummary,
    '',
    if (scan.state == HealthScanState.done) healthHeadline(l10n, crop, assessment),
    for (final r in assessment.ranked.take(3)) '• ${issueName(l10n, r)} (${confidenceWord(l10n, r.confidence)})',
    if (scan.diagnosis?.issues.isNotEmpty ?? false)
      if (scan.diagnosis!.issues.first.visibleSigns case final signs?) '${l10n.healthWhatWeSee}: $signs',
    if (scan.diagnosis?.demo ?? false) l10n.healthDemo,
    '',
    l10n.healthDisclaimer,
  ];
  return lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}

/// Shares the report with the scan's photos through the share sheet.
Future<void> shareHealthScan(WidgetRef ref, AppLocalizations l10n, String scanId) async {
  final view = ref.read(healthAssessmentProvider(scanId)).value;
  if (view == null) return;
  final (scan, crop, assessment) = view;
  final planting = scan.plantingId == null ? null : ref.read(growthProvider).value?.planting(scan.plantingId!);
  final store = ref.read(photoStoreProvider);
  final photos = [for (final p in scan.photoPaths) ?await store.read(p)];
  await ref.read(shareServiceProvider).share(
        subject: l10n.shareReportTitle,
        text: healthReport(
          l10n: l10n,
          scan: scan,
          crop: crop,
          assessment: assessment,
          fieldName: planting?.fieldName,
          plantedOn: planting == null ? null : l10n.plantedOn(longDate.format(planting.plantingDate)),
        ),
        photos: photos,
      );
}
