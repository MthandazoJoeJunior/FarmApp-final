import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/crop.dart';
import '../domain/growth_benchmarks.dart';
import '../domain/growth_models.dart';

final shortDate = DateFormat('d MMM');
final longDate = DateFormat('d MMM yyyy');

/// "12" for whole numbers, "12.5" otherwise.
String cm(double v) => v.toStringAsFixed(v.roundToDouble() == v || v >= 100 ? 0 : 1).replaceAll(RegExp(r'\.0$'), '');

String statusLabel(AppLocalizations l10n, GrowthStatus s) => switch (s) {
      GrowthStatus.onTrack => l10n.statusOnTrack,
      GrowthStatus.slightlyBehind => l10n.statusSlightlyBehind,
      GrowthStatus.behind => l10n.statusBehind,
      GrowthStatus.ahead => l10n.statusAhead,
      GrowthStatus.noBenchmark => l10n.statusNoBenchmark,
    };

/// Status as a chip: always text plus colour.
class GrowthStatusChip extends StatelessWidget {
  const GrowthStatusChip(this.status, {super.key});

  final GrowthStatus status;

  @override
  Widget build(BuildContext context) {
    final kind = switch (status) {
      GrowthStatus.onTrack || GrowthStatus.ahead => CropStatus.good,
      GrowthStatus.slightlyBehind || GrowthStatus.noBenchmark => CropStatus.watch,
      GrowthStatus.behind => CropStatus.actNow,
    };
    return StatusChip(status: kind, label: statusLabel(AppLocalizations.of(context), status));
  }
}

/// "Seed Co Maize Growers Guide, page 17; ..."
String sourceList(CropCatalog catalog, Iterable<SourceRef> refs) =>
    {for (final r in refs) '${catalog.sources[r.file] ?? r.file}, page ${r.page}'}.join('; ');

/// This planting's scans against the expected band.
class GrowthChart extends StatelessWidget {
  const GrowthChart({super.key, required this.scans, required this.benchmarks});

  final List<GrowthScan> scans;

  /// The crop's benchmark points (the band), may be empty.
  final List<Benchmark> benchmarks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final colors = EasyFarmColors.of(context);
    final points = [
      for (final s in scans)
        if (s.day != null) FlSpot(s.day!.toDouble(), s.averageCm),
    ];
    final band = [for (final b in benchmarks) b];
    final maxX = [
      ...points.map((p) => p.x),
      ...band.map((b) => b.daysAfterEmergence.toDouble()),
      7.0,
    ].reduce((a, b) => a > b ? a : b);
    final maxY = [
      ...points.map((p) => p.y),
      ...band.map((b) => b.maxCm),
      10.0,
    ].reduce((a, b) => a > b ? a : b);

    LineChartBarData line(List<FlSpot> spots, Color c, {bool dots = true, double width = 3}) => LineChartBarData(
          spots: spots,
          color: c,
          barWidth: width,
          isCurved: false,
          dotData: FlDotData(show: dots),
        );

    final bandColor = colors.accent.withValues(alpha: 0.7);
    final bars = <LineChartBarData>[
      if (band.length > 1) ...[
        line([for (final b in band) FlSpot(b.daysAfterEmergence.toDouble(), b.minCm)], bandColor, dots: false, width: 2),
        line([for (final b in band) FlSpot(b.daysAfterEmergence.toDouble(), b.maxCm)], bandColor, dots: false, width: 2),
      ],
      // Each benchmark day as a thick bar from min to max, so a single
      // benchmark is still visible.
      for (final b in band)
        line([FlSpot(b.daysAfterEmergence.toDouble(), b.minCm), FlSpot(b.daysAfterEmergence.toDouble(), b.maxCm)],
            bandColor,
            dots: false,
            width: 12),
      if (points.isNotEmpty) line(points, theme.colorScheme.primary),
    ];

    return Semantics(
      label: '${l10n.progressTitle}: ${[for (final p in points) '${p.x.round()}: ${cm(p.y)} cm'].join(', ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: maxX + 3,
                minY: 0,
                maxY: maxY * 1.2,
                lineBarsData: bars,
                betweenBarsData: band.length > 1 ? [BetweenBarsData(fromIndex: 0, toIndex: 1, color: colors.good.withValues(alpha: 0.25))] : const [],
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    axisNameWidget: Text(l10n.chartDays, style: theme.textTheme.labelSmall),
                    sideTitles: const SideTitles(showTitles: true, reservedSize: 24, interval: 7),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36)),
                ),
              ),
            ),
          ),
          const SizedBox(height: Spacing.sm),
          Wrap(
            spacing: Spacing.lg,
            children: [
              if (band.isNotEmpty) _Legend(color: bandColor, label: l10n.chartExpected),
              _Legend(color: theme.colorScheme.primary, label: l10n.chartYours),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 16, height: 6, color: color),
          const SizedBox(width: Spacing.xs),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      );
}

/// Simple drawing for the photo guide: a plant, an upright ruler beside it,
/// and a phone about 1 m away held at mid-height.
class PhotoGuideDrawing extends StatelessWidget {
  const PhotoGuideDrawing({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = EasyFarmColors.of(context);
    return Semantics(
      label: AppLocalizations.of(context).measureGuideTitle,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: CustomPaint(
          painter: _GuidePainter(
            ground: scheme.tertiary,
            plant: scheme.primary,
            ruler: c.accent,
            phone: scheme.onSurface,
            line: scheme.outline,
          ),
        ),
      ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  _GuidePainter({required this.ground, required this.plant, required this.ruler, required this.phone, required this.line});

  final Color ground;
  final Color plant;
  final Color ruler;
  final Color phone;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = h * 0.85;
    final stroke = Paint()
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Soil.
    canvas.drawLine(Offset(w * 0.05, base), Offset(w * 0.95, base), stroke..color = ground);

    // Plant: a stem and leaves.
    final px = w * 0.72;
    final top = h * 0.18;
    canvas.drawLine(Offset(px, base), Offset(px, top), stroke..color = plant);
    for (var k = 0; k < 4; k++) {
      final y = base - (base - top) * (0.2 + k * 0.2);
      final dir = k.isEven ? 1 : -1;
      final leaf = Path()
        ..moveTo(px, y)
        ..quadraticBezierTo(px + dir * w * 0.06, y - h * 0.08, px + dir * w * 0.1, y - h * 0.02);
      canvas.drawPath(leaf, stroke..color = plant);
    }

    // Upright ruler next to the plant, with 5 cm marks.
    final rx = w * 0.64;
    final rTop = base - (base - top) * 0.45;
    canvas.drawRect(Rect.fromLTRB(rx - 5, rTop, rx + 5, base), Paint()..color = ruler);
    for (var k = 1; k < 6; k++) {
      final y = base - (base - rTop) * k / 6;
      canvas.drawLine(Offset(rx - 5, y), Offset(rx + 1, y), Paint()..color = phone..strokeWidth = 1.5);
    }

    // Phone at mid-height, about 1 m away.
    final mid = (base + top) / 2;
    final phoneRect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(w * 0.18, mid), width: 18, height: 32), const Radius.circular(4));
    canvas.drawRRect(phoneRect, stroke..color = phone);

    // Sight lines to the top and bottom of the plant.
    final dash = Paint()
      ..color = line
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(w * 0.18 + 9, mid), Offset(px, top), dash);
    canvas.drawLine(Offset(w * 0.18 + 9, mid), Offset(px, base), dash);

    // "1 m" arrow on the ground.
    final ay = base + h * 0.08;
    canvas.drawLine(Offset(w * 0.18, ay), Offset(rx, ay), dash);
    final tp = TextPainter(
      text: TextSpan(text: '~1 m', style: TextStyle(color: phone, fontSize: 12, fontWeight: FontWeight.w700, fontFamily: 'NunitoSans')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((w * 0.18 + rx) / 2 - tp.width / 2, ay - tp.height - 2));
  }

  @override
  bool shouldRepaint(covariant _GuidePainter old) =>
      old.ground != ground || old.plant != plant || old.ruler != ruler || old.phone != phone;
}
