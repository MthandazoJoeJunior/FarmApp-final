import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/common.dart';

/// Weather summary on Home. Placeholder until the weather feature (Prompt 3),
/// which will fetch data through the Easy Farm backend proxy.
class WeatherSummaryCard extends StatelessWidget {
  const WeatherSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InfoCard(
      icon: Icons.wb_cloudy_outlined,
      title: l10n.weatherTitle,
      body: l10n.weatherPlaceholder,
      trailing: Chip(label: Text(l10n.comingSoon), visualDensity: VisualDensity.compact),
    );
  }
}
