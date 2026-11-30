import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../farm/farm_providers.dart';
import '../domain/weather_models.dart';
import '../weather_providers.dart';
import 'weather_widgets.dart';

/// Home weather card: today, rain over the next 3 days, the single most
/// important advice. Tapping opens the weather screen.
class WeatherSummaryCard extends ConsumerWidget {
  const WeatherSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final farm = ref.watch(activeFarmProvider);
    final weather = ref.watch(weatherProvider);
    final advice = ref.watch(adviceProvider);
    final now = ref.watch(clockProvider)();

    if (farm.hasValue && farm.value == null) {
      return InfoCard(
        key: const Key('weatherCardNoFarm'),
        icon: Icons.wb_cloudy_outlined,
        title: l10n.weatherTitle,
        body: l10n.setFarmLocationBody,
        footer: OutlinedButton.icon(
          onPressed: () => context.push(AppRoutes.farm),
          icon: const Icon(Icons.place_outlined),
          label: Text(l10n.setFarmLocation),
        ),
      );
    }

    return switch (weather) {
      AsyncData(value: final data?) => InfoCard(
          key: const Key('weatherCard'),
          icon: Icons.wb_cloudy_outlined,
          title: l10n.weatherTitle,
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.weather),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (data.forecast.day(now) case final today?)
                Text(
                  l10n.todayWeather(fmtDeg(today.tempMaxC), fmtDeg(today.tempMinC), fmtMm(today.precipitationMm ?? 0)),
                  style: theme.textTheme.bodyLarge,
                ),
              Text(l10n.next3DaysRain(fmtMm(_next3(data.forecast, now))), style: theme.textTheme.bodyMedium),
              if (advice.value?.top case final top?) ...[
                const SizedBox(height: Spacing.md),
                StatusChip(status: statusFor(top.severity), label: top.title),
              ],
              const SizedBox(height: Spacing.sm),
              Text(
                data.isStale
                    ? l10n.weatherOfflineNote(timeAgo(l10n, data.fetchedAt, now))
                    : l10n.updatedAgo(timeAgo(l10n, data.fetchedAt, now)),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      AsyncError() => InfoCard(
          key: const Key('weatherCardError'),
          icon: Icons.cloud_off_outlined,
          title: l10n.weatherTitle,
          body: l10n.weatherUnavailable,
          footer: OutlinedButton.icon(
            onPressed: () => ref.invalidate(weatherProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.retry),
          ),
        ),
      _ => InfoCard(
          icon: Icons.wb_cloudy_outlined,
          title: l10n.weatherTitle,
          child: const LinearProgressIndicator(),
        ),
    };
  }

  static double _next3(WeatherSnapshot w, DateTime now) {
    var sum = 0.0;
    for (var k = 1; k <= 3; k++) {
      sum += w.day(now.add(Duration(days: k)))?.precipitationMm ?? 0;
    }
    return sum;
  }
}
