import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../domain/advice.dart';
import '../domain/weather_models.dart';

/// "just now", "3 hours ago", …
String timeAgo(AppLocalizations l10n, DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 2) return l10n.justNow;
  if (d.inHours < 1) return l10n.minutesAgo(d.inMinutes);
  if (d.inDays < 1) return l10n.hoursAgo(d.inHours);
  return l10n.daysAgo(d.inDays);
}

String fmtMm(double v) => v < 10 ? v.toStringAsFixed(1) : v.round().toString();
String fmtDeg(double? v) => v == null ? '–' : v.round().toString();

CropStatus statusFor(AdviceSeverity s) => switch (s) {
      AdviceSeverity.good => CropStatus.good,
      AdviceSeverity.watch => CropStatus.watch,
      AdviceSeverity.actNow => CropStatus.actNow,
    };

/// One piece of advice, with "Why?" showing the numbers the rule used.
class AdviceCard extends StatelessWidget {
  const AdviceCard({super.key, required this.advice});

  final Advice advice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusChip(status: statusFor(advice.severity)),
            const SizedBox(height: Spacing.sm),
            Text(advice.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: Spacing.xs),
            Text(advice.explanation, style: theme.textTheme.bodyMedium),
            if (advice.data.isNotEmpty)
              Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: Spacing.sm),
                  title: Text(l10n.adviceWhy, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final d in advice.data)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Spacing.xs),
                        child: Text('${d.label}: ${d.value}', style: theme.textTheme.bodyMedium),
                      ),
                  ],
                ),
              )
            else
              const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    );
  }
}

/// Simple bar chart of daily rain for the next 16 days.
class RainChart extends StatelessWidget {
  const RainChart({super.key, required this.days});

  final List<DailyWeather> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final maxRain = days.fold<double>(0, (m, d) => math.max(m, d.precipitationMm ?? 0));
    final top = math.max(10.0, (maxRain / 10).ceil() * 10.0);
    final dayFmt = DateFormat('d');
    final weekday = DateFormat('E');
    return Semantics(
      label: '${l10n.rainChartTitle}: '
          '${days.map((d) => '${weekday.format(d.date)} ${fmtMm(d.precipitationMm ?? 0)} mm').join(', ')}',
      excludeSemantics: true,
      child: SizedBox(
        height: 200,
        child: BarChart(
          BarChartData(
            maxY: top,
            alignment: BarChartAlignment.spaceAround,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                  '${weekday.format(days[group.x].date)} ${dayFmt.format(days[group.x].date)}\n${fmtMm(rod.toY)} mm',
                  TextStyle(color: theme.colorScheme.onInverseSurface, fontWeight: FontWeight.w600),
                ),
                getTooltipColor: (_) => theme.colorScheme.inverseSurface,
              ),
            ),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: top / 2,
              getDrawingHorizontalLine: (_) => FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: top / 2,
                  getTitlesWidget: (v, meta) => Text(v.round().toString(), style: theme.textTheme.bodySmall),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (v, meta) {
                    final i = v.toInt();
                    if (i % 3 != 0 || i >= days.length) return const SizedBox.shrink();
                    return Text(dayFmt.format(days[i].date), style: theme.textTheme.bodySmall);
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < days.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: days[i].precipitationMm ?? 0,
                    width: 10,
                    color: theme.colorScheme.primary,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}
