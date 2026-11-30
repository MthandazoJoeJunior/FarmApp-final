import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme/spacing.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/crop.dart';
import '../../farm/domain/farm.dart';
import '../domain/seed_recommender.dart';
import '../domain/seed_variety.dart';

String maturityLabel(AppLocalizations l10n, MaturityGroup g) => switch (g) {
      MaturityGroup.ultraEarly => l10n.maturityUltraEarly,
      MaturityGroup.veryEarly => l10n.maturityVeryEarly,
      MaturityGroup.early => l10n.maturityEarly,
      MaturityGroup.medium => l10n.maturityMedium,
      MaturityGroup.late => l10n.maturityLate,
    };

String bandLabel(AppLocalizations l10n, AltitudeBand b) => switch (b) {
      AltitudeBand.lowveld => l10n.bandLowveld,
      AltitudeBand.middleveld => l10n.bandMiddleveld,
      AltitudeBand.highveld => l10n.bandHighveld,
    };

String fmtNumber(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

String diseaseName(CropCatalog? crops, String cropId, String diseaseId) {
  for (final d in crops?.byId(cropId)?.diseases ?? const <Disease>[]) {
    if (d.id == diseaseId) return d.name;
  }
  return diseaseId.replaceAll('_', ' ');
}

/// One-line reason for a pick, in plain English.
String reasonText(AppLocalizations l10n, SeedReason r, {CropCatalog? crops, String? cropId, String? regionLabel}) {
  final v = r.values;
  return switch (r.code) {
    ReasonCode.lateStart => l10n.seedReasonLateStart(v['days'] as int),
    ReasonCode.droughtTolerant => l10n.seedReasonDrought,
    ReasonCode.highYieldWetSeason => l10n.seedReasonHighYield(fmtNumber(v['yield'] as num)),
    ReasonCode.diseaseTolerant => l10n.seedReasonDisease(diseaseName(crops, cropId ?? '', v['disease'] as String)),
    ReasonCode.fitsSeason => l10n.seedReasonFits(v['days'] as int, v['left'] as int),
    ReasonCode.listedForRegion => l10n.seedReasonListed(
        regionLabel ?? v['region'] as String,
        (v['irrigated'] as bool) ? l10n.seedIrrigated : l10n.seedDryland,
      ),
    ReasonCode.regionNotPublished => l10n.seedReasonRegionUnknown,
    ReasonCode.daysUnknown => l10n.seedReasonDaysUnknown,
    ReasonCode.noVarietyFits => l10n.seedReasonNoneFit(v['days'] as int, v['left'] as int),
  };
}

/// Maturity group with the Seed Co animal for maize, e.g. "🐒 Tsoko · Very early".
String maturityWithAnimal(AppLocalizations l10n, SeedVariety v, SeedCatalog catalog) {
  final group = v.maturityGroup == null ? null : maturityLabel(l10n, v.maturityGroup!);
  final animal = v.animal == null ? null : catalog.animals[v.animal];
  return [if (animal != null) '${animal.emoji} ${animal.displayName}', ?group].join(' · ');
}

/// Small facts as chips: maturity, days, yield, drought, disease tolerance.
class VarietyChips extends StatelessWidget {
  const VarietyChips({super.key, required this.variety, required this.catalog, this.days, this.band, this.crops, this.maxDiseaseChips});

  final SeedVariety variety;
  final SeedCatalog catalog;
  final DayRange? days;
  final AltitudeBand? band;
  final CropCatalog? crops;

  /// Cards show only a few disease chips (tolerant first); the detail page shows all.
  final int? maxDiseaseChips;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final v = variety;
    final diseases = v.diseaseTolerance.entries.toList()
      ..sort((a, b) => a.value.index.compareTo(b.value.index));
    final shown = maxDiseaseChips == null ? diseases : diseases.take(maxDiseaseChips!).toList();
    final hidden = diseases.length - shown.length;
    Widget chip(String text) => Chip(label: Text(text), visualDensity: VisualDensity.compact);
    final maturity = maturityWithAnimal(l10n, v, catalog);
    return Wrap(
      spacing: Spacing.sm,
      runSpacing: Spacing.xs,
      children: [
        if (maturity.isNotEmpty) chip(maturity),
        if (days != null)
          chip(band != null && v.daysByBand?[band] != null
              ? l10n.seedDaysBand(days.toString(), bandLabel(l10n, band!))
              : l10n.seedDays(days.toString())),
        if (v.yieldPotentialTHa != null) chip(l10n.seedYield(fmtNumber(v.yieldPotentialTHa!))),
        if (v.droughtTolerance == StressTolerance.high)
          StatusChip(status: CropStatus.good, label: l10n.seedDroughtHigh)
        else if (v.droughtTolerance == StressTolerance.medium)
          StatusChip(status: CropStatus.watch, label: l10n.seedDroughtMedium),
        if (v.climateSmart) chip(l10n.seedClimateSmart),
        for (final e in shown)
          StatusChip(
            status: e.value == DiseaseLevel.tolerant ? CropStatus.good : CropStatus.watch,
            label: e.value == DiseaseLevel.tolerant
                ? l10n.seedDiseaseT(diseaseName(crops, v.cropId, e.key))
                : l10n.seedDiseaseMT(diseaseName(crops, v.cropId, e.key)),
          ),
        if (hidden > 0) chip('+$hidden'),
      ],
    );
  }
}

/// A variety with its reason; tap for the detail page.
class VarietyCard extends StatelessWidget {
  const VarietyCard({
    super.key,
    required this.pick,
    required this.catalog,
    this.band,
    this.crops,
    this.regionLabel,
    this.showChips = true,
  });

  final SeedPick pick;
  final SeedCatalog catalog;
  final AltitudeBand? band;
  final CropCatalog? crops;
  final String? regionLabel;
  final bool showChips;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = pick.variety;
    final company = catalog.company(v.company);
    return InfoCard(
      key: Key('variety_${v.id}'),
      title: v.name,
      trailing: company?.sponsored == true ? Chip(label: Text(l10n.seedSponsored)) : const Icon(Icons.chevron_right),
      onTap: () => context.push(AppRoutes.variety(v.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(v.company ?? l10n.seedCompanyUnknown, style: theme.textTheme.bodySmall),
          if (pick.reasons.isNotEmpty) ...[
            const SizedBox(height: Spacing.xs),
            Text(
              reasonText(l10n, pick.reasons.first, crops: crops, cropId: v.cropId, regionLabel: regionLabel),
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (showChips) ...[
            const SizedBox(height: Spacing.sm),
            VarietyChips(variety: v, catalog: catalog, days: pick.days, band: band, crops: crops, maxDiseaseChips: 2),
          ],
        ],
      ),
    );
  }
}

String lastChecked(AppLocalizations l10n, DateTime d) => l10n.seedLastChecked(DateFormat('d MMM y').format(d));
