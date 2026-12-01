import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../domain/growth_models.dart';

enum HandleId { refBottom, refTop, plantBase, plantTop }

String handleLabel(AppLocalizations l10n, HandleId id) => switch (id) {
      HandleId.refBottom => l10n.handleRefBottom,
      HandleId.refTop => l10n.handleRefTop,
      HandleId.plantBase => l10n.handlePlantBase,
      HandleId.plantTop => l10n.handlePlantTop,
    };

PixelPoint handleAt(Handles h, HandleId id) => switch (id) {
      HandleId.refBottom => h.refBottom,
      HandleId.refTop => h.refTop,
      HandleId.plantBase => h.plantBase,
      HandleId.plantTop => h.plantTop,
    };

Handles moveHandle(Handles h, HandleId id, PixelPoint p) => switch (id) {
      HandleId.refBottom => h.copyWith(refBottom: p),
      HandleId.refTop => h.copyWith(refTop: p),
      HandleId.plantBase => h.copyWith(plantBase: p),
      HandleId.plantTop => h.copyWith(plantTop: p),
    };

/// The photo with four draggable dots. A magnifier shows what is under the
/// finger while dragging. Positions are kept in image pixels.
class HeightMeasureView extends StatefulWidget {
  const HeightMeasureView({
    super.key,
    required this.image,
    required this.imageWidth,
    required this.imageHeight,
    required this.handles,
    required this.onChanged,
    this.maxHeight = 460,
  });

  final Uint8List image;
  final int imageWidth;
  final int imageHeight;
  final Handles handles;
  final ValueChanged<Handles> onChanged;
  final double maxHeight;

  @override
  State<HeightMeasureView> createState() => _HeightMeasureViewState();
}

class _HeightMeasureViewState extends State<HeightMeasureView> {
  HandleId? _dragging;

  static const _dot = 48.0;
  static const _loupe = 110.0;
  static const _loupeLift = 96.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = EasyFarmColors.of(context);
    final w = widget.imageWidth.toDouble();
    final h = widget.imageHeight.toDouble();

    return LayoutBuilder(builder: (context, constraints) {
      final scale = math.min(constraints.maxWidth / w, widget.maxHeight / h);
      final viewW = w * scale;
      final viewH = h * scale;
      final dx = (constraints.maxWidth - viewW) / 2;

      Offset toView(PixelPoint p) => Offset(dx + p.x * scale, p.y * scale);
      PixelPoint toImage(Offset o) =>
          PixelPoint(((o.dx - dx) / scale).clamp(0, w).toDouble(), (o.dy / scale).clamp(0, h).toDouble());

      Color colorOf(HandleId id) =>
          id == HandleId.refBottom || id == HandleId.refTop ? colors.accent : colors.good;
      IconData iconOf(HandleId id) =>
          id == HandleId.refTop || id == HandleId.plantTop ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down;

      final dragging = _dragging;
      return SizedBox(
        height: viewH,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: dx,
              top: 0,
              width: viewW,
              height: viewH,
              child: Image.memory(widget.image, fit: BoxFit.fill, gaplessPlayback: true),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LinesPainter(
                    ref: (toView(widget.handles.refBottom), toView(widget.handles.refTop)),
                    plant: (toView(widget.handles.plantBase), toView(widget.handles.plantTop)),
                    refColor: colors.accent,
                    plantColor: colors.good,
                  ),
                ),
              ),
            ),
            for (final id in HandleId.values)
              () {
                final v = toView(handleAt(widget.handles, id));
                return Positioned(
                  left: v.dx - _dot / 2,
                  top: v.dy - _dot / 2,
                  child: Semantics(
                    label: handleLabel(l10n, id),
                    // Claims the finger at once, so dragging a dot never scrolls the page.
                    child: RawGestureDetector(
                      key: Key('handle_${id.name}'),
                      behavior: HitTestBehavior.opaque,
                      gestures: {
                        ImmediateMultiDragGestureRecognizer:
                            GestureRecognizerFactoryWithHandlers<ImmediateMultiDragGestureRecognizer>(
                          ImmediateMultiDragGestureRecognizer.new,
                          (r) => r.onStart = (_) {
                            setState(() => _dragging = id);
                            return _HandleDrag(
                              onUpdate: (delta) {
                                final now = toView(handleAt(widget.handles, id)) + delta;
                                widget.onChanged(moveHandle(widget.handles, id, toImage(now)));
                              },
                              onEnd: () {
                                if (mounted) setState(() => _dragging = null);
                              },
                            );
                          },
                        ),
                      },
                      child: SizedBox(
                        width: _dot,
                        height: _dot,
                        child: Center(
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: colorOf(id).withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Icon(iconOf(id), size: 20, color: Colors.black),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }(),
            if (dragging != null)
              () {
                final v = toView(handleAt(widget.handles, dragging));
                return Positioned(
                  left: v.dx - _loupe / 2,
                  top: v.dy - _loupe / 2 - _loupeLift,
                  child: IgnorePointer(
                    child: RawMagnifier(
                      size: const Size(_loupe, _loupe),
                      magnificationScale: 2.5,
                      focalPointOffset: const Offset(0, _loupeLift),
                      decoration: MagnifierDecoration(
                        shape: CircleBorder(side: BorderSide(color: colorOf(dragging), width: 3)),
                      ),
                      child: const Center(child: Icon(Icons.add, size: 18, color: Colors.white)),
                    ),
                  ),
                );
              }(),
          ],
        ),
      );
    });
  }
}

class _HandleDrag implements Drag {
  _HandleDrag({required this.onUpdate, required this.onEnd});

  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;

  @override
  void update(DragUpdateDetails details) => onUpdate(details.delta);

  @override
  void end(DragEndDetails details) => onEnd();

  @override
  void cancel() => onEnd();
}

/// Colour key under the photo.
class HandleLegend extends StatelessWidget {
  const HandleLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = EasyFarmColors.of(context);
    Widget item(Color c, IconData icon, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 10, backgroundColor: c, child: Icon(icon, size: 16, color: Colors.black)),
            const SizedBox(width: Spacing.xs),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        );
    return Wrap(
      spacing: Spacing.md,
      runSpacing: Spacing.xs,
      children: [
        item(colors.accent, Icons.keyboard_arrow_down, l10n.handleRefBottom),
        item(colors.accent, Icons.keyboard_arrow_up, l10n.handleRefTop),
        item(colors.good, Icons.keyboard_arrow_down, l10n.handlePlantBase),
        item(colors.good, Icons.keyboard_arrow_up, l10n.handlePlantTop),
      ],
    );
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter({required this.ref, required this.plant, required this.refColor, required this.plantColor});

  final (Offset, Offset) ref;
  final (Offset, Offset) plant;
  final Color refColor;
  final Color plantColor;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(ref.$1, ref.$2, p..color = refColor);
    canvas.drawLine(plant.$1, plant.$2, p..color = plantColor);
  }

  @override
  bool shouldRepaint(covariant _LinesPainter old) => old.ref != ref || old.plant != plant;
}
