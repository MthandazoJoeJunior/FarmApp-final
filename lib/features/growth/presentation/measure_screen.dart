import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/navigation_guards.dart';
import '../../farm/farm_providers.dart';
import '../data/photo_service.dart';
import '../domain/growth_benchmarks.dart';
import '../domain/growth_models.dart';
import '../domain/height.dart';
import '../growth_providers.dart';
import 'growth_widgets.dart';
import 'height_measure_view.dart';

enum _Step { guide, measure, plants }

enum _AutoState { idle, busy, placed, noReference, offline }

class _Measured {
  const _Measured(this.photo, this.measurement);

  final PreparedPhoto photo;
  final PlantMeasurement measurement;
}

/// Photo guide -> photo -> four dots -> height, for 3-5 plants, then the result.
/// Works fully offline; the "place the dots for me" button is optional.
class MeasureScreen extends ConsumerStatefulWidget {
  const MeasureScreen({super.key, required this.plantingId, this.initialPhoto});

  final String plantingId;

  /// A photo from the Health check ("Check my crop" runs both on the same photos).
  final PreparedPhoto? initialPhoto;

  @override
  ConsumerState<MeasureScreen> createState() => _MeasureScreenState();
}

class _MeasureScreenState extends ConsumerState<MeasureScreen> {
  var _step = _Step.guide;
  var _reference = ReferenceKind.ruler30;
  final _length = TextEditingController();
  final _plants = <_Measured>[];
  PreparedPhoto? _photo;
  Handles? _handles;
  int? _leaves;
  var _auto = _AutoState.idle;
  var _lastOrigin = PhotoOrigin.camera;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialPhoto;
    if (p != null) {
      _photo = p;
      _handles = Handles.defaults(p.width.toDouble(), p.height.toDouble());
      _step = _Step.measure;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recoverLost());
    }
  }

  /// If Android killed the app while the camera was open, put that photo back.
  Future<void> _recoverLost() async {
    final raw = await ref.read(photoSourceProvider).recoverLost();
    if (raw != null && mounted) await _pick(PhotoOrigin.camera, recovered: raw);
  }

  @override
  void dispose() {
    _length.dispose();
    super.dispose();
  }

  double? get _referenceCm =>
      _reference.fixedCm ?? double.tryParse(_length.text.trim().replaceAll(',', '.')).let((v) => v > 0 ? v : null);

  double? get _height => _handles == null || _referenceCm == null ? null : heightFromHandles(_handles!, _referenceCm!);

  bool get _hasWork => _plants.isNotEmpty || _photo != null;

  Future<void> _pick(PhotoOrigin origin, {Uint8List? recovered}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    _lastOrigin = origin;
    setState(() => _busy = true);
    try {
      final raw = recovered ?? await ref.read(photoSourceProvider).pick(origin);
      if (raw == null) return;
      final prepared = await ref.read(photoPreparerProvider)(raw);
      if (prepared == null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
        return;
      }
      setState(() {
        _photo = prepared;
        _handles = Handles.defaults(prepared.width.toDouble(), prepared.height.toDouble());
        _leaves = null;
        _auto = _AutoState.idle;
        _step = _Step.measure;
      });
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _autoPlace(String cropId) async {
    final photo = _photo;
    if (photo == null) return;
    setState(() => _auto = _AutoState.busy);
    try {
      final r = await ref.read(growthVisionServiceProvider).analyse(
            jpeg: photo.bytes,
            width: photo.width,
            height: photo.height,
            cropId: cropId,
            reference: _reference,
          );
      if (!mounted || _photo != photo) return;
      final h = r.handles;
      setState(() {
        if (h == null) {
          _auto = _AutoState.noReference;
        } else {
          _handles = h;
          _leaves ??= r.leafCountEstimate;
          _auto = _AutoState.placed;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _auto = _AutoState.offline);
    }
  }

  void _savePlant() {
    final height = _height;
    if (height == null || _photo == null) return;
    setState(() {
      _plants.add(_Measured(
        _photo!,
        PlantMeasurement(
          heightCm: height,
          reference: _reference,
          referenceCm: _referenceCm!,
          handles: _handles,
          imageWidth: _photo!.width,
          imageHeight: _photo!.height,
          leafCount: _leaves,
          autoPlaced: _auto == _AutoState.placed,
        ),
      ));
      _photo = null;
      _handles = null;
      _step = _Step.plants;
    });
  }

  Future<void> _finish(GrowthDeps deps, Planting planting) async {
    setState(() => _busy = true);
    final now = ref.read(clockProvider)();
    final store = ref.read(photoStoreProvider);
    final scanId = newGrowthId('scan', now);
    final measured = <PlantMeasurement>[];
    for (final (i, m) in _plants.indexed) {
      final path = await store.save('${scanId}_$i.jpg', m.photo.bytes);
      final x = m.measurement;
      measured.add(PlantMeasurement(
        heightCm: x.heightCm,
        reference: x.reference,
        referenceCm: x.referenceCm,
        handles: x.handles,
        photoPath: path,
        imageWidth: x.imageWidth,
        imageHeight: x.imageHeight,
        leafCount: x.leafCount,
        autoPlaced: x.autoPlaced,
      ));
    }
    final e = deps.benchmarks.expectationFor(planting, now);
    final avg = averageHeight([for (final m in measured) m.heightCm]);
    final scan = GrowthScan(
      id: scanId,
      plantingId: planting.id,
      date: now,
      plants: measured,
      status: e is ExpectedBand
          ? statusFor(avg, e.minCm, e.maxCm, slightlyBehindPct: deps.benchmarks.settings.slightlyBehindPct)
          : GrowthStatus.noBenchmark,
      expectedMinCm: e is ExpectedBand ? e.minCm : null,
      expectedMaxCm: e is ExpectedBand ? e.maxCm : null,
      day: e.day,
      fromPlantingDate: e.fromPlantingDate,
    );
    await ref.read(growthProvider.notifier).saveScan(scan);
    if (!mounted) return;
    _plants.clear();
    context.pushReplacement(AppRoutes.growthResult(scanId));
  }

  Future<void> _onBack() async {
    switch (_step) {
      case _Step.measure:
        setState(() {
          _photo = null;
          _handles = null;
          _step = _plants.isEmpty ? _Step.guide : _Step.plants;
        });
      case _Step.plants || _Step.guide:
        final navigator = Navigator.of(context);
        if (!_hasWork || await DiscardChangesGuard.confirm(context)) navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final deps = ref.watch(growthDepsProvider);
    final title = switch (_step) {
      _Step.guide => l10n.measureGuideTitle,
      _Step.measure => l10n.measureTitle(_plants.length + 1),
      _Step.plants => l10n.plantsMeasuredTitle,
    };
    return PopScope(
      canPop: _step == _Step.guide && !_hasWork,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: EasyFarmAppBar(title: title),
        body: AsyncValueView(
          value: deps,
          builder: (context, d) {
            final planting = d.growth.planting(widget.plantingId);
            if (planting == null) return EmptyState(icon: Icons.search_off, title: l10n.loadError);
            final body = switch (_step) {
              _Step.guide => _guide(context),
              _Step.measure => _measure(context, planting.cropId),
              _Step.plants => _plantsList(context, d, planting),
            };
            return Stack(
              children: [
                body,
                if (_busy) const Positioned.fill(child: ColoredBox(color: Color(0x33000000), child: Center(child: CircularProgressIndicator()))),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _photoButtons(BuildContext context, {bool enabled = true}) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            key: const Key('takePhoto'),
            onPressed: enabled && !_busy ? () => _pick(PhotoOrigin.camera) : null,
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(l10n.takePhoto),
          ),
        ),
        const SizedBox(width: Spacing.md),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('pickPhoto'),
            onPressed: enabled && !_busy ? () => _pick(PhotoOrigin.gallery) : null,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l10n.chooseFromGallery),
          ),
        ),
      ],
    );
  }

  Widget _guide(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget step(int n, String text) => Padding(
          padding: const EdgeInsets.only(bottom: Spacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(radius: 12, child: Text('$n', style: theme.textTheme.labelMedium)),
              const SizedBox(width: Spacing.md),
              Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
            ],
          ),
        );
    final needsLength = _reference.fixedCm == null;
    return ListView(
      padding: Spacing.screen,
      children: [
        const Card(child: Padding(padding: EdgeInsets.all(Spacing.md), child: PhotoGuideDrawing())),
        const SizedBox(height: Spacing.md),
        step(1, l10n.measureStep1),
        step(2, l10n.measureStep2),
        step(3, l10n.measureStep3),
        step(4, l10n.measureStep4),
        InfoCard(icon: Icons.scatter_plot_outlined, body: l10n.measureSpreadTip),
        SectionHeader(title: l10n.referenceTitle),
        RadioGroup<ReferenceKind>(
          groupValue: _reference,
          onChanged: (v) => setState(() {
            _reference = v!;
            _length.text = v == ReferenceKind.stick ? '50' : '';
          }),
          child: Column(
            children: [
              for (final (kind, label) in [
                (ReferenceKind.ruler30, l10n.refRuler),
                (ReferenceKind.a4, l10n.refA4),
                (ReferenceKind.stick, l10n.refStick),
                (ReferenceKind.custom, l10n.refCustom),
              ])
                RadioListTile<ReferenceKind>(
                  key: Key('ref_${kind.name}'),
                  contentPadding: EdgeInsets.zero,
                  value: kind,
                  title: Text(label),
                ),
            ],
          ),
        ),
        if (_reference == ReferenceKind.stick)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.md),
            child: Text(l10n.refStickHow, style: theme.textTheme.bodyMedium),
          ),
        if (needsLength)
          TextField(
            key: const Key('referenceLength'),
            controller: _length,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l10n.refLengthLabel, suffixText: 'cm'),
            onChanged: (_) => setState(() {}),
          ),
        const SizedBox(height: Spacing.xl),
        _photoButtons(context, enabled: _referenceCm != null),
      ],
    );
  }

  Widget _measure(BuildContext context, String cropId) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final photo = _photo!;
    final height = _height;
    final autoText = switch (_auto) {
      _AutoState.idle => null,
      _AutoState.busy => l10n.autoPlacing,
      _AutoState.placed => l10n.autoPlaced,
      _AutoState.noReference => l10n.autoNoReference,
      _AutoState.offline => l10n.autoOffline,
    };
    return ListView(
      padding: Spacing.screen,
      children: [
        Text(l10n.dragHandlesHelp, style: theme.textTheme.bodyMedium),
        const SizedBox(height: Spacing.md),
        HeightMeasureView(
          image: photo.bytes,
          imageWidth: photo.width,
          imageHeight: photo.height,
          handles: _handles!,
          onChanged: (h) => setState(() => _handles = h),
        ),
        const SizedBox(height: Spacing.sm),
        const HandleLegend(),
        const SizedBox(height: Spacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Text(
              height == null
                  ? l10n.heightNeedsReference
                  : l10n.heightResult(cm(height), cm(HeightEstimate(height).low), cm(HeightEstimate(height).high)),
              key: const Key('heightResult'),
              style: theme.textTheme.titleLarge,
            ),
          ),
        ),
        const SizedBox(height: Spacing.sm),
        Text(l10n.leafCountQuestion, style: theme.textTheme.titleSmall),
        Row(
          children: [
            IconButton.outlined(
              key: const Key('leafMinus'),
              tooltip: '-1',
              onPressed: (_leaves ?? 0) > 0 ? () => setState(() => _leaves = _leaves! - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Text(
                _leaves == null ? l10n.leafCountNone : '${_leaves!}',
                key: const Key('leafCount'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ),
            IconButton.outlined(
              key: const Key('leafPlus'),
              tooltip: '+1',
              onPressed: () => setState(() => _leaves = (_leaves ?? 0) + 1),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: Spacing.md),
        if (autoText != null) ...[
          Text(autoText, key: const Key('autoMessage'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: Spacing.sm),
        ],
        TextButton.icon(
          key: const Key('autoPlace'),
          onPressed: _auto == _AutoState.busy ? null : () => _autoPlace(cropId),
          icon: const Icon(Icons.auto_fix_high_outlined),
          label: Text(l10n.autoPlace),
        ),
        const SizedBox(height: Spacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('retake'),
                onPressed: _busy ? null : () => _pick(_lastOrigin),
                icon: const Icon(Icons.refresh),
                label: Text(l10n.retake),
              ),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: FilledButton.icon(
                key: const Key('savePlant'),
                onPressed: height == null ? null : _savePlant,
                icon: const Icon(Icons.check),
                label: Text(l10n.savePlant),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _plantsList(BuildContext context, GrowthDeps deps, Planting planting) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: Spacing.screen,
      children: [
        for (final (i, m) in _plants.indexed)
          Card(
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(m.photo.bytes, width: 48, height: 48, fit: BoxFit.cover),
              ),
              title: Text(l10n.plantHeightLine(i + 1, cm(m.measurement.heightCm))),
              subtitle: m.measurement.leafCount == null ? null : Text(l10n.plantLeaves(m.measurement.leafCount!)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.delete,
                onPressed: () => setState(() => _plants.removeAt(i)),
              ),
            ),
          ),
        if (_plants.length < 3) ...[
          const SizedBox(height: Spacing.sm),
          InfoCard(icon: Icons.scatter_plot_outlined, body: l10n.measureMoreTip),
        ],
        SectionHeader(title: l10n.measureAnother),
        _photoButtons(context),
        const SizedBox(height: Spacing.xl),
        FilledButton.tonalIcon(
          key: const Key('finishCheck'),
          onPressed: _plants.isEmpty || _busy ? null : () => _finish(deps, planting),
          icon: const Icon(Icons.insights_outlined),
          label: Text(l10n.finishCheck),
        ),
      ],
    );
  }
}

extension<T extends Object> on T? {
  R? let<R>(R? Function(T v) f) => this == null ? null : f(this as T);
}
