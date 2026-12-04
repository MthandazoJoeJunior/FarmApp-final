import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/navigation_guards.dart';
import '../../farm/farm_providers.dart';
import '../../growth/data/photo_service.dart';
import '../../growth/growth_providers.dart';
import '../domain/photo_quality.dart';
import '../health_providers.dart';

enum _Slot { leaf, leafBack, plant }

class _Shot {
  const _Shot(this.photo, this.quality, {this.accepted = false});

  final PreparedPhoto photo;
  final PhotoQuality quality;

  /// The farmer chose "Use it anyway" despite a quality problem.
  final bool accepted;

  bool get usable => quality.ok || accepted;
}

/// Health check capture: confirm the crop, take 1–3 photos, check them on the
/// phone, then send. Reuses the Growth check camera and photo preparation.
class HealthCaptureScreen extends ConsumerStatefulWidget {
  const HealthCaptureScreen({super.key, this.plantingId, this.cropId, this.mockScenario, this.returnResult = false});

  /// Opened from the chat: go back with the scan id instead of showing the result.
  final bool returnResult;

  final String? plantingId;
  final String? cropId;

  /// Demo/test only: asks the mocked backend for a fixed scenario.
  final String? mockScenario;

  @override
  ConsumerState<HealthCaptureScreen> createState() => _HealthCaptureScreenState();
}

class _HealthCaptureScreenState extends ConsumerState<HealthCaptureScreen> {
  final _shots = <_Slot, _Shot>{};
  String? _crop;
  var _busy = false;
  var _sending = false;

  @override
  void initState() {
    super.initState();
    _crop = widget.cropId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverLost());
  }

  /// If Android killed the app while the camera was open, put that photo back.
  Future<void> _recoverLost() async {
    final raw = await ref.read(photoSourceProvider).recoverLost();
    if (raw == null || !mounted) return;
    final slot = _Slot.values.firstWhere((s) => !_shots.containsKey(s), orElse: () => _Slot.leaf);
    await _take(slot, PhotoOrigin.camera, recovered: raw);
  }

  Future<void> _take(_Slot slot, PhotoOrigin origin, {Uint8List? recovered}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final raw = recovered ?? await ref.read(photoSourceProvider).pick(origin);
      if (raw == null) return;
      final prepared = await ref.read(photoPreparerProvider)(raw);
      if (prepared == null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
        return;
      }
      final quality = await ref.read(photoQualityCheckerProvider)(prepared.bytes);
      setState(() => _shots[slot] = _Shot(prepared, quality));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send(GrowthDeps deps) async {
    final crop = _crop;
    if (crop == null) return;
    setState(() => _sending = true);
    final l10n = AppLocalizations.of(context);
    final planting = widget.plantingId == null ? null : deps.growth.planting(widget.plantingId!);
    final now = ref.read(clockProvider)();
    String? stage;
    if (planting != null) {
      final day = deps.benchmarks.expectationFor(planting, now).day;
      final current = [for (final s in deps.benchmarks.stagesFor(planting)) if (s.isCurrent(now)) s.marker.label];
      stage = [if (day >= 0) l10n.healthGrowthStageDay(day), ...current].join('; ');
    }
    final slots = [for (final s in _Slot.values) if (_shots.containsKey(s)) s];
    final scan = await ref.read(healthProvider.notifier).submit(HealthDraft(
          cropId: crop,
          plantingId: planting?.id,
          photos: [for (final s in slots) _shots[s]!.photo],
          plantPhotoIndex: slots.contains(_Slot.plant) ? slots.indexOf(_Slot.plant) : null,
          regionId: ref.read(appSettingsProvider).regionId,
          growthStage: stage,
          weatherSummary: ref.read(weatherSummaryProvider),
          mockScenario: widget.mockScenario,
        ));
    if (!mounted) return;
    _shots.clear();
    if (widget.returnResult) {
      context.pop(scan.id);
    } else {
      context.pushReplacement(AppRoutes.healthResult(scan.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final deps = ref.watch(growthDepsProvider);
    return DiscardChangesGuard(
      isDirty: _shots.isNotEmpty && !_sending,
      child: Scaffold(
        appBar: EasyFarmAppBar(title: l10n.healthCaptureTitle),
        body: AsyncValueView(
          value: deps,
          builder: (context, d) {
            final planting = widget.plantingId == null ? null : d.growth.planting(widget.plantingId!);
            _crop ??= planting?.cropId;
            final ready = _crop != null && (_shots[_Slot.leaf]?.usable ?? false) && _shots.values.every((s) => s.usable);
            return Stack(
              children: [
                ListView(
                  padding: Spacing.screen,
                  children: [
                    Text(l10n.healthCaptureIntro, style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: Spacing.lg),
                    DropdownButtonFormField<String>(
                      key: const Key('healthCrop'),
                      initialValue: _crop,
                      decoration: InputDecoration(labelText: l10n.fieldCrop),
                      items: [for (final c in d.crops.crops) DropdownMenuItem(value: c.id, child: Text(c.name))],
                      onChanged: (v) => setState(() => _crop = v),
                    ),
                    const SizedBox(height: Spacing.lg),
                    for (final slot in _Slot.values) ...[
                      _SlotCard(
                        key: Key('slot_${slot.name}'),
                        title: switch (slot) {
                          _Slot.leaf => l10n.healthSlotLeaf,
                          _Slot.leafBack => l10n.healthSlotLeafBack,
                          _Slot.plant => l10n.healthSlotPlant,
                        },
                        shot: _shots[slot],
                        busy: _busy,
                        onTake: (o) => _take(slot, o),
                        onRemove: () => setState(() => _shots.remove(slot)),
                        onAccept: () => setState(() => _shots[slot] = _Shot(_shots[slot]!.photo, _shots[slot]!.quality, accepted: true)),
                      ),
                      const SizedBox(height: Spacing.md),
                    ],
                    Text(l10n.healthPrivacy, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: Spacing.lg),
                    FilledButton.icon(
                      key: const Key('sendHealthCheck'),
                      onPressed: ready && !_sending ? () => _send(d) : null,
                      icon: const Icon(Icons.search),
                      label: Text(l10n.checkMyCropButton),
                    ),
                    const SizedBox(height: Spacing.md),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.symptomChecker(_crop)),
                      icon: const Icon(Icons.checklist),
                      label: Text(l10n.symptomCheckerButton),
                    ),
                  ],
                ),
                if (_sending || _busy)
                  Positioned.fill(
                    child: ColoredBox(
                      color: const Color(0x55000000),
                      child: Center(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(Spacing.xl),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CircularProgressIndicator(),
                                if (_sending) ...[const SizedBox(height: Spacing.md), Text(l10n.healthSending)],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    super.key,
    required this.title,
    required this.shot,
    required this.busy,
    required this.onTake,
    required this.onRemove,
    required this.onAccept,
  });

  final String title;
  final _Shot? shot;
  final bool busy;
  final ValueChanged<PhotoOrigin> onTake;
  final VoidCallback onRemove;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = shot;
    final tips = [
      for (final p in s?.quality.problems ?? const <PhotoProblem>[])
        switch (p) {
          PhotoProblem.blurry => l10n.healthTipBlurry,
          PhotoProblem.dark => l10n.healthTipDark,
          PhotoProblem.tooSmall => l10n.healthTipSmall,
        },
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: Spacing.sm),
            if (s != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(s.photo.bytes, width: 96, height: 96, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: s.quality.ok || s.accepted
                        ? Row(children: [
                            const Icon(Icons.check_circle_outline),
                            const SizedBox(width: Spacing.xs),
                            Flexible(child: Text(l10n.healthPhotoOk)),
                          ])
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final t in tips)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: Spacing.xs),
                                  child: Text(t, key: const Key('qualityTip'), style: TextStyle(color: theme.colorScheme.error)),
                                ),
                              TextButton(onPressed: onAccept, child: Text(l10n.useAnyway)),
                            ],
                          ),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.sm),
            ],
            Wrap(
              spacing: Spacing.sm,
              runSpacing: Spacing.sm,
              children: [
                FilledButton.tonalIcon(
                  key: Key('${(key as ValueKey).value}_camera'),
                  onPressed: busy ? null : () => onTake(PhotoOrigin.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(s == null ? l10n.takePhoto : l10n.retake),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : () => onTake(PhotoOrigin.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.chooseFromGallery),
                ),
                if (s != null)
                  IconButton(onPressed: onRemove, tooltip: l10n.removePhoto, icon: const Icon(Icons.delete_outline)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
