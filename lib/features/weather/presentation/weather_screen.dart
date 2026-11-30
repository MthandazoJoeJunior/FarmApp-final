import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/launch.dart';
import '../../../core/widgets/common.dart';
import '../../farm/domain/farm.dart';
import '../../farm/farm_providers.dart';
import '../data/weather_repository.dart';
import '../domain/weather_models.dart';
import '../weather_providers.dart';
import 'weather_widgets.dart';

/// Rain chart, temperatures, seasonal outlook, rain gauge and all advice.
/// Pull down to refresh.
class WeatherScreen extends ConsumerWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final weather = ref.watch(weatherProvider);
    final farm = ref.watch(activeFarmProvider).value;

    return Scaffold(
      appBar: EasyFarmAppBar(
        title: l10n.weatherTitle,
        actions: [
          IconButton(
            tooltip: l10n.farmTitle,
            icon: const Icon(Icons.place_outlined),
            onPressed: () => context.push(AppRoutes.farm),
          ),
        ],
      ),
      body: switch (weather) {
        AsyncValue(value: final data?) => RefreshIndicator(
            onRefresh: () => ref.read(weatherProvider.notifier).refresh(),
            child: _WeatherBody(data: data, farm: farm),
          ),
        AsyncValue(hasValue: true) => EmptyState(
            icon: Icons.place_outlined,
            title: l10n.setFarmLocation,
            message: l10n.setFarmLocationBody,
            action: FilledButton(onPressed: () => context.push(AppRoutes.farm), child: Text(l10n.setFarmLocation)),
          ),
        AsyncError() => ErrorState(
            message: l10n.weatherUnavailable,
            onRetry: () => ref.invalidate(weatherProvider),
          ),
        _ => const LoadingSkeleton(),
      },
    );
  }
}

class _WeatherBody extends ConsumerWidget {
  const _WeatherBody({required this.data, required this.farm});

  final WeatherData data;
  final Farm? farm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final today = dateOnly(now);
    final report = ref.watch(adviceProvider).value;
    final rules = ref.watch(weatherRulesProvider).value;
    final gauge = ref.watch(rainGaugeProvider).value ?? const <RainGaugeReading>[];
    final ahead = data.forecast.daysFrom(today).take(16).toList();
    final week = ahead.take(7).toList();
    final dayFmt = DateFormat('EEE d MMM');

    String seasonalWords() {
      final pct = data.seasonal?.percentAnomaly(today, rules?.int_('seasonal', 'months') ?? 3);
      if (pct == null || rules == null) return l10n.seasonalUnknown;
      if (pct <= rules.num_('seasonal', 'below_normal_percent')) return l10n.seasonalBelow;
      if (pct >= rules.num_('seasonal', 'above_normal_percent')) return l10n.seasonalAbove;
      return l10n.seasonalNear;
    }

    final children = <Widget>[
      if (farm != null)
        Text(
          [farm!.name, ?farm!.district, if (farm!.elevationM != null) '${farm!.elevationM!.round()} m'].join(' · '),
          style: theme.textTheme.titleSmall,
        ),
      Text(
        data.isStale
            ? l10n.weatherOfflineNote(timeAgo(l10n, data.fetchedAt, now))
            : l10n.updatedAgo(timeAgo(l10n, data.fetchedAt, now)),
        style: theme.textTheme.bodySmall,
      ),
      SectionHeader(title: l10n.adviceTitle),
      if (report == null || report.advice.isEmpty)
        InfoCard(body: l10n.noAdvice)
      else
        for (final a in report.advice) AdviceCard(advice: a),
      SectionHeader(title: l10n.rainChartTitle),
      Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.sm, Spacing.lg, Spacing.lg, Spacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: Spacing.sm, bottom: Spacing.sm),
                child: Text(l10n.rainChartAxis, style: theme.textTheme.bodySmall),
              ),
              RainChart(days: ahead),
            ],
          ),
        ),
      ),
      SectionHeader(title: l10n.temperaturesTitle),
      Card(
        child: Column(
          children: [
            for (final d in week)
              ListTile(
                dense: false,
                title: Text(dayFmt.format(d.date)),
                trailing: Text(l10n.tempRange(fmtDeg(d.tempMaxC), fmtDeg(d.tempMinC)), style: theme.textTheme.titleSmall),
                subtitle: Text(l10n.mmValue(fmtMm(d.precipitationMm ?? 0))),
              ),
          ],
        ),
      ),
      SectionHeader(title: l10n.seasonalTitle),
      InfoCard(icon: Icons.calendar_month_outlined, body: seasonalWords(), footer: Text(l10n.seasonalNote, style: theme.textTheme.bodySmall)),
      SectionHeader(
        title: l10n.rainGaugeTitle,
        action: TextButton.icon(
          onPressed: () => context.push(AppRoutes.rainGauge),
          icon: const Icon(Icons.add),
          label: Text(l10n.rainGaugeAdd),
        ),
      ),
      InfoCard(
        body: l10n.rainGaugeBody,
        child: gauge.isEmpty
            ? Text(l10n.rainGaugeEmpty, style: theme.textTheme.bodySmall)
            : Column(
                children: [
                  for (final g in gauge.take(10))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(dayFmt.format(g.date)),
                      subtitle: Text(l10n.mmValue(fmtMm(g.mm))),
                      trailing: IconButton(
                        tooltip: l10n.rainGaugeDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => ref.read(rainGaugeProvider.notifier).remove(g.date),
                      ),
                    ),
                ],
              ),
      ),
      const SizedBox(height: Spacing.lg),
      DisclaimerBanner(onTalkToExpert: () => context.go(AppRoutes.contacts)),
      const SizedBox(height: Spacing.md),
      Center(
        child: TextButton.icon(
          onPressed: () => openLink(context, Uri.parse('https://open-meteo.com/')),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(l10n.openMeteoAttribution),
        ),
      ),
      const SizedBox(height: Spacing.xl),
    ];

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: Spacing.screen,
      itemCount: children.length,
      separatorBuilder: (_, i) => SizedBox(height: children[i] is SectionHeader ? 0 : Spacing.sm),
      itemBuilder: (_, i) => children[i],
    );
  }
}
