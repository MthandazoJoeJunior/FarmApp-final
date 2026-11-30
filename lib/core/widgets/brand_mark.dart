import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/colors.dart';

/// The Easy Farm leaf mark: a white leaf on a green rounded square.
/// The same drawing is used to generate the launcher icon and splash.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.background = BrandColors.cropGreen, this.rounded = true});

  final double size;
  final Color background;
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: LeafPainter(background: background, rounded: rounded),
      ),
    );
  }
}

/// Draws the leaf. [leafScale] is the leaf size relative to the canvas.
class LeafPainter extends CustomPainter {
  const LeafPainter({
    this.background = BrandColors.cropGreen,
    this.leaf = Colors.white,
    this.rounded = true,
    this.leafScale = 0.62,
  });

  final Color? background;
  final Color leaf;
  final bool rounded;
  final double leafScale;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (background != null) {
      final rect = Offset.zero & size;
      final paint = Paint()..color = background!;
      if (rounded) {
        canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(s * 0.22)), paint);
      } else {
        canvas.drawRect(rect, paint);
      }
    }

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 4);
    final h = s * leafScale; // leaf length
    final w = h * 0.56; // leaf width

    final body = Path()
      ..moveTo(0, -h / 2)
      ..cubicTo(w * 0.75, -h * 0.28, w * 0.62, h * 0.30, 0, h / 2)
      ..cubicTo(-w * 0.62, h * 0.30, -w * 0.75, -h * 0.28, 0, -h / 2)
      ..close();
    canvas.drawPath(body, Paint()..color = leaf..isAntiAlias = true);

    // Midrib and two side veins cut out in the background colour.
    final vein = Paint()
      ..color = background ?? BrandColors.cropGreen
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.035;
    canvas.drawLine(Offset(0, -h * 0.30), Offset(0, h * 0.58), vein);
    for (final y in [-0.08, 0.14]) {
      canvas.drawLine(Offset(0, h * (y + 0.12)), Offset(w * 0.26, h * y), vein);
      canvas.drawLine(Offset(0, h * (y + 0.12)), Offset(-w * 0.26, h * y), vein);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LeafPainter oldDelegate) =>
      oldDelegate.background != background || oldDelegate.leaf != leaf || oldDelegate.leafScale != leafScale;
}
