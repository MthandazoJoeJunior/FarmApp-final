/// Ranks seed varieties for a farm. Pure Dart.
///
/// Ranking uses fit only — region, water source, days left in the season,
/// rainfall outlook, altitude band and disease tolerance. It never looks at
/// the company or brand.
library;

import '../../farm/domain/farm.dart';
import 'seed_variety.dart';

enum Season { summer, winter }

class SeedQuery {
  const SeedQuery({
    required this.cropId,
    this.regionId,
    this.irrigated = false,
    this.plantingDate,
    this.seasonEnd,
    this.outlookPercent,
    this.band,
    this.diseasesOfConcern = const {},
    this.droughtResilientOnly = false,
  });

  final String cropId;
  final String? regionId;
  final bool irrigated;

  /// Planned or actual planting date.
  final DateTime? plantingDate;

  /// Typical end of the rainy season for the region (month, day) — regions.json `season_end`.
  final ({int month, int day})? seasonEnd;

  /// Seasonal rainfall outlook, % above (+) or below (−) normal.
  final double? outlookPercent;
  final AltitudeBand? band;

  /// Disease ids common in the area or seen in the farmer's scans.
  final Set<String> diseasesOfConcern;
  final bool droughtResilientOnly;

  /// Dryland days from planting to the season end, or null if unknown.
  int? get daysLeft {
    final p = plantingDate;
    final e = seasonEnd;
    if (irrigated || p == null || e == null) return null;
    var end = DateTime(p.year, e.month, e.day);
    if (end.isBefore(p)) end = DateTime(p.year + 1, e.month, e.day);
    return end.difference(DateTime(p.year, p.month, p.day)).inDays;
  }
}

enum ReasonCode {
  lateStart,
  droughtTolerant,
  highYieldWetSeason,
  diseaseTolerant,
  fitsSeason,
  listedForRegion,
  regionNotPublished,
  daysUnknown,
  noVarietyFits,
}

class SeedReason {
  const SeedReason(this.code, [this.values = const {}]);

  final ReasonCode code;
  final Map<String, Object> values;
}

class SeedPick {
  const SeedPick({
    required this.variety,
    required this.score,
    required this.reasons,
    this.days,
    required this.regionConfirmed,
  });

  final SeedVariety variety;
  final double score;

  /// Most important first; the UI shows the first as the one-line reason.
  final List<SeedReason> reasons;

  /// Days to maturity used for this farm (altitude band, or the group range).
  final DayRange? days;
  final bool regionConfirmed;
}

/// Seed Co's "spread the risk" advice for maize.
class SpreadRiskPlan {
  const SpreadRiskPlan({required this.main, this.earlier, this.later});

  /// About half the area.
  final SeedVariety main;

  /// About a quarter; plant last.
  final SeedVariety? earlier;

  /// About a quarter; plant first.
  final SeedVariety? later;
}

class SeedRecommendation {
  const SeedRecommendation({required this.top, required this.all, this.spread, this.noneFit = false, this.daysLeft});

  /// Best three picks for the farm.
  final List<SeedPick> top;

  /// Every variety that passed the filters, best first.
  final List<SeedPick> all;
  final SpreadRiskPlan? spread;

  /// True when no variety is expected to mature before the season ends;
  /// [top] then holds the earliest ones, with a warning reason.
  final bool noneFit;
  final int? daysLeft;
}

class SeedRecommender {
  const SeedRecommender(this.catalog, {this.belowNormalPercent = -15, this.aboveNormalPercent = 15, this.lateStartDays = 140});

  final SeedCatalog catalog;
  final double belowNormalPercent;
  final double aboveNormalPercent;

  /// Fewer days left than this counts as a late start.
  final int lateStartDays;

  /// Days to maturity for this farm, or null if unknown or not recommended for the band.
  DayRange? daysFor(SeedVariety v, AltitudeBand? band) {
    if (band != null && v.notRecommendedBands.contains(band)) return null;
    final byBand = band == null ? null : v.daysByBand?[band];
    if (byBand != null) return byBand;
    if (v.daysByBand != null && v.daysByBand!.isNotEmpty && band == null) {
      final all = v.daysByBand!.values;
      return DayRange(all.map((d) => d.min).reduce((a, b) => a < b ? a : b), all.map((d) => d.max).reduce((a, b) => a > b ? a : b));
    }
    if (v.daysMax != null) return DayRange(v.daysMin ?? v.daysMax!, v.daysMax!);
    if (v.cropId == 'maize' && v.maturityGroup != null) return catalog.groupDays[v.maturityGroup];
    return null;
  }

  SeedRecommendation recommend(SeedQuery q) {
    final daysLeft = q.daysLeft;
    var picks = _rank(q, checkDays: true);
    // Varieties with unknown days cannot be shown to fit, so they do not count.
    final noneFit = daysLeft != null && !picks.any((p) => p.days != null);
    if (noneFit) {
      // Nothing matures in time: show the earliest varieties with a warning.
      picks = [
        for (final p in _rank(q, checkDays: false)..sort((a, b) => (a.days?.max ?? 999).compareTo(b.days?.max ?? 999)))
          SeedPick(
            variety: p.variety,
            score: p.score,
            days: p.days,
            regionConfirmed: p.regionConfirmed,
            reasons: [SeedReason(ReasonCode.noVarietyFits, {'days': p.days?.max ?? 0, 'left': daysLeft}), ...p.reasons],
          ),
      ];
    }

    // Top picks come from varieties whose region fit is confirmed, if there are any.
    final confirmedPicks = [for (final p in picks) if (p.regionConfirmed) p];
    final top = (confirmedPicks.isNotEmpty ? confirmedPicks : picks).take(3).toList();
    return SeedRecommendation(
      top: top,
      all: picks,
      spread: q.cropId == 'maize' && !noneFit ? _spread(confirmedPicks) : null,
      noneFit: noneFit,
      daysLeft: daysLeft,
    );
  }

  List<SeedPick> _rank(SeedQuery q, {required bool checkDays}) {
    final daysLeft = q.daysLeft;
    final picks = <SeedPick>[];
    final below = q.outlookPercent != null && q.outlookPercent! <= belowNormalPercent;
    final above = q.outlookPercent != null && q.outlookPercent! >= aboveNormalPercent;
    final late = daysLeft != null && daysLeft < lateStartDays;

    for (final v in catalog.forCrop(q.cropId)) {
      if (!v.active) continue;
      if (q.droughtResilientOnly && !v.droughtResilient) continue;
      if (q.band != null && v.notRecommendedBands.contains(q.band)) continue;

      final regions = v.regionsFor(irrigated: q.irrigated);
      final confirmed = regions != null && q.regionId != null && regions.contains(q.regionId);
      if (regions != null && !confirmed) continue; // listed for other regions/water only

      final days = daysFor(v, q.band);
      if (checkDays && daysLeft != null && days != null && days.max > daysLeft) continue;

      var score = 0.0;
      final reasons = <SeedReason>[];
      final dMax = days?.max;
      if (late && dMax != null) {
        score += (170 - dMax) * 0.1;
        reasons.add(SeedReason(ReasonCode.lateStart, {'days': dMax}));
      }
      if (below) {
        if (v.droughtTolerance == StressTolerance.high) score += 3;
        if (v.droughtTolerance == StressTolerance.medium) score += 1;
        if (v.climateSmart) score += 1;
        if (dMax != null) score += (170 - dMax) * 0.05;
        if (v.droughtTolerance == StressTolerance.high || v.climateSmart) reasons.add(const SeedReason(ReasonCode.droughtTolerant));
      } else if (above) {
        score += (v.yieldPotentialTHa ?? 0) * 0.3;
        if (dMax != null) score += (dMax - 120) * 0.05;
        if (v.yieldPotentialTHa != null) {
          reasons.add(SeedReason(ReasonCode.highYieldWetSeason, {'yield': v.yieldPotentialTHa!}));
        }
      } else {
        score += (v.yieldPotentialTHa ?? 0) * 0.2;
      }
      for (final d in q.diseasesOfConcern) {
        final level = v.diseaseTolerance[d];
        if (level == DiseaseLevel.tolerant) score += 1.5;
        if (level == DiseaseLevel.moderatelyTolerant) score += 0.75;
        if (level != null) reasons.add(SeedReason(ReasonCode.diseaseTolerant, {'disease': d}));
      }
      if (days == null) {
        score -= 1;
        reasons.add(const SeedReason(ReasonCode.daysUnknown));
      } else if (daysLeft != null) {
        reasons.add(SeedReason(ReasonCode.fitsSeason, {'days': days.max, 'left': daysLeft}));
      }
      if (confirmed) {
        reasons.add(SeedReason(ReasonCode.listedForRegion, {'region': q.regionId!, 'irrigated': q.irrigated}));
      } else {
        score -= 2;
        reasons.add(const SeedReason(ReasonCode.regionNotPublished));
      }
      picks.add(SeedPick(variety: v, score: score, reasons: reasons, days: days, regionConfirmed: confirmed));
    }

    // Best first; ties by earlier maturity, then name — never by company.
    picks.sort((a, b) {
      final s = b.score.compareTo(a.score);
      if (s != 0) return s;
      final d = (a.days?.max ?? 999).compareTo(b.days?.max ?? 999);
      return d != 0 ? d : a.variety.name.compareTo(b.variety.name);
    });

    return picks;
  }

  /// Half the area to the best-suited variety, a quarter each to an earlier
  /// and a later one (Maize Growers Guide, PDF page 14).
  SpreadRiskPlan? _spread(List<SeedPick> picks) {
    if (picks.isEmpty) return null;
    final main = picks.first;
    int order(SeedPick p) => p.variety.maturityGroup?.index ?? -1;
    SeedPick? earlier, later;
    for (final p in picks.skip(1)) {
      if (earlier == null && order(p) >= 0 && order(p) < order(main)) earlier = p;
      if (later == null && order(p) > order(main)) later = p;
    }
    return SpreadRiskPlan(main: main.variety, earlier: earlier?.variety, later: later?.variety);
  }
}
