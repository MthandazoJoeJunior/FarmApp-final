/// Expected growth per crop, from `assets/data/growth_benchmarks.json`. Pure Dart.
library;

import '../../../data/models/crop.dart' show SourceRef;
import 'growth_models.dart';

SourceRef? _src(Object? j) => j is Map ? SourceRef.fromJson(j.cast<String, dynamic>()) : null;

/// Height band expected a number of days after emergence.
class Benchmark {
  const Benchmark({
    required this.daysAfterEmergence,
    required this.minCm,
    required this.maxCm,
    this.leafStage,
    this.leavesMin,
    this.leavesMax,
    this.note,
    this.source,
    this.needsReview = false,
  });

  factory Benchmark.fromJson(Map<String, dynamic> j) => Benchmark(
        daysAfterEmergence: j['days_after_emergence'] as int,
        minCm: (j['min_height_cm'] as num).toDouble(),
        maxCm: (j['max_height_cm'] as num).toDouble(),
        leafStage: j['expected_leaf_stage'] as String?,
        leavesMin: j['leaves_min'] as int?,
        leavesMax: j['leaves_max'] as int?,
        note: j['note'] as String?,
        source: _src(j['source']),
        needsReview: j['needs_agronomist_review'] as bool? ?? false,
      );

  final int daysAfterEmergence;
  final double minCm;
  final double maxCm;
  final String? leafStage;
  final int? leavesMin;
  final int? leavesMax;
  final String? note;
  final SourceRef? source;
  final bool needsReview;
}

enum StageBasis { planting, emergence }

/// A growth stage or task window, e.g. "Top-dress window (4-6 weeks)".
class StageMarker {
  const StageMarker({
    required this.id,
    required this.label,
    required this.basis,
    required this.fromDay,
    this.toDay,
    this.note,
    this.source,
    this.needsReview = false,
  });

  factory StageMarker.fromJson(Map<String, dynamic> j) => StageMarker(
        id: j['id'] as String,
        label: j['label'] as String,
        basis: StageBasis.values.byName(j['basis'] as String),
        fromDay: j['from_day'] as int,
        toDay: j['to_day'] as int?,
        note: j['note'] as String?,
        source: _src(j['source']),
        needsReview: j['needs_agronomist_review'] as bool? ?? false,
      );

  final String id;
  final String label;
  final StageBasis basis;
  final int fromDay;

  /// Null = open-ended ("after day 90").
  final int? toDay;
  final String? note;
  final SourceRef? source;
  final bool needsReview;
}

class MatureHeight {
  const MatureHeight({required this.variety, required this.heightCm, this.note, this.source, this.needsReview = false});

  factory MatureHeight.fromJson(Map<String, dynamic> j) => MatureHeight(
        variety: j['variety'] as String,
        heightCm: (j['height_cm'] as num).toDouble(),
        note: j['note'] as String?,
        source: _src(j['source']),
        needsReview: j['needs_agronomist_review'] as bool? ?? false,
      );

  final String variety;
  final double heightCm;
  final String? note;
  final SourceRef? source;
  final bool needsReview;
}

class CropBenchmarks {
  const CropBenchmarks({
    this.emergenceDaysAfterPlanting,
    this.benchmarks = const [],
    this.stages = const [],
    this.matureHeights = const [],
    this.needsReview = false,
  });

  factory CropBenchmarks.fromJson(Map<String, dynamic> j) => CropBenchmarks(
        emergenceDaysAfterPlanting: j['emergence_days_after_planting'] as int?,
        benchmarks: [
          for (final b in (j['benchmarks'] as List?) ?? const []) Benchmark.fromJson((b as Map).cast<String, dynamic>()),
        ]..sort((a, b) => a.daysAfterEmergence.compareTo(b.daysAfterEmergence)),
        stages: [
          for (final s in (j['stages'] as List?) ?? const []) StageMarker.fromJson((s as Map).cast<String, dynamic>()),
        ],
        matureHeights: [
          for (final m in (j['mature_heights'] as List?) ?? const [])
            MatureHeight.fromJson((m as Map).cast<String, dynamic>()),
        ],
        needsReview: j['needs_agronomist_review'] as bool? ?? false,
      );

  final int? emergenceDaysAfterPlanting;
  final List<Benchmark> benchmarks;
  final List<StageMarker> stages;
  final List<MatureHeight> matureHeights;
  final bool needsReview;
}

class BenchmarkSettings {
  const BenchmarkSettings({
    this.matchWindowDays = 4,
    this.maxInterpolationGapDays = 21,
    this.slightlyBehindPct = 20,
    this.heightUncertaintyPct = 10,
    this.defaultEmergenceDays = 7,
    this.plantingExtraWindowDays = 4,
    this.plantingWidenPct = 15,
  });

  factory BenchmarkSettings.fromJson(Map<String, dynamic> j) {
    final p = (j['planting_date_basis'] as Map?)?.cast<String, dynamic>() ?? const {};
    return BenchmarkSettings(
      matchWindowDays: j['match_window_days'] as int? ?? 4,
      maxInterpolationGapDays: j['max_interpolation_gap_days'] as int? ?? 21,
      slightlyBehindPct: (j['slightly_behind_pct'] as num?)?.toDouble() ?? 20,
      heightUncertaintyPct: (j['height_uncertainty_pct'] as num?)?.toDouble() ?? 10,
      defaultEmergenceDays: j['default_emergence_days_after_planting'] as int? ?? 7,
      plantingExtraWindowDays: p['extra_window_days'] as int? ?? 4,
      plantingWidenPct: (p['widen_pct'] as num?)?.toDouble() ?? 15,
    );
  }

  final int matchWindowDays;
  final int maxInterpolationGapDays;
  final double slightlyBehindPct;
  final double heightUncertaintyPct;
  final int defaultEmergenceDays;
  final int plantingExtraWindowDays;
  final double plantingWidenPct;
}

/// What to expect on a day, or why there is nothing to compare with.
sealed class Expectation {
  const Expectation({required this.day, required this.fromPlantingDate});

  /// Days after emergence (estimated from planting when [fromPlantingDate]).
  final int day;
  final bool fromPlantingDate;
}

class ExpectedBand extends Expectation {
  const ExpectedBand({
    required super.day,
    required super.fromPlantingDate,
    required this.minCm,
    required this.maxCm,
    required this.benchmark,
    this.interpolated = false,
  });

  final double minCm;
  final double maxCm;

  /// The nearest benchmark used (for its leaf stage, note and source).
  final Benchmark benchmark;
  final bool interpolated;
}

enum NoBenchmarkReason { noCropData, noDataForDay, beforeEmergence }

class NoBenchmark extends Expectation {
  const NoBenchmark(this.reason, {required super.day, required super.fromPlantingDate});

  final NoBenchmarkReason reason;
}

/// A stage marker placed on the calendar for one planting.
class DatedStage {
  const DatedStage(this.marker, this.from, this.to);

  final StageMarker marker;
  final DateTime from;
  final DateTime? to;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Compares calendar days only, so a stage ending today is still current today.
  bool isCurrent(DateTime d) => !_day(d).isBefore(from) && (to == null || !_day(d).isAfter(to!));
  bool isUpcoming(DateTime d) => _day(d).isBefore(from);
}

class GrowthBenchmarks {
  const GrowthBenchmarks({required this.settings, required this.crops});

  factory GrowthBenchmarks.fromJson(Map<String, dynamic> j) => GrowthBenchmarks(
        settings: BenchmarkSettings.fromJson((j['settings'] as Map).cast<String, dynamic>()),
        crops: {
          for (final e in (j['crops'] as Map).entries)
            e.key as String: CropBenchmarks.fromJson((e.value as Map).cast<String, dynamic>()),
        },
      );

  final BenchmarkSettings settings;
  final Map<String, CropBenchmarks> crops;

  CropBenchmarks forCrop(String cropId) => crops[cropId] ?? const CropBenchmarks(needsReview: true);

  bool hasHeights(String cropId) => forCrop(cropId).benchmarks.isNotEmpty;

  /// Emergence day used for [p]: the recorded one, or planting + the crop's usual delay.
  DateTime emergenceFor(Planting p) =>
      p.emergenceDate ??
      p.plantingDate.add(Duration(days: forCrop(p.cropId).emergenceDaysAfterPlanting ?? settings.defaultEmergenceDays));

  /// The height band for [p] on [date].
  ///
  /// With an emergence date the band is used as is. Without one, days are
  /// estimated from the planting date and the band and day window are wider.
  Expectation expectationFor(Planting p, DateTime date) {
    final fromPlanting = p.emergenceDate == null;
    final day = daysBetween(emergenceFor(p), date);
    final crop = forCrop(p.cropId);
    if (crop.benchmarks.isEmpty) {
      return NoBenchmark(NoBenchmarkReason.noCropData, day: day, fromPlantingDate: fromPlanting);
    }
    if (day < 0) return NoBenchmark(NoBenchmarkReason.beforeEmergence, day: day, fromPlantingDate: fromPlanting);

    final window = settings.matchWindowDays + (fromPlanting ? settings.plantingExtraWindowDays : 0);
    final widen = fromPlanting ? settings.plantingWidenPct / 100 : 0.0;
    ExpectedBand band(double min, double max, Benchmark b, {bool interpolated = false}) => ExpectedBand(
          day: day,
          fromPlantingDate: fromPlanting,
          minCm: min * (1 - widen),
          maxCm: max * (1 + widen),
          benchmark: b,
          interpolated: interpolated,
        );

    // Nearest benchmark inside the window.
    Benchmark? nearest;
    for (final b in crop.benchmarks) {
      final d = (b.daysAfterEmergence - day).abs();
      if (d <= window && (nearest == null || d < (nearest.daysAfterEmergence - day).abs())) nearest = b;
    }
    if (nearest != null) return band(nearest.minCm, nearest.maxCm, nearest);

    // Straight line between two neighbouring benchmarks that are close enough.
    for (var k = 0; k < crop.benchmarks.length - 1; k++) {
      final a = crop.benchmarks[k];
      final b = crop.benchmarks[k + 1];
      if (a.daysAfterEmergence < day &&
          day < b.daysAfterEmergence &&
          b.daysAfterEmergence - a.daysAfterEmergence <= settings.maxInterpolationGapDays) {
        final t = (day - a.daysAfterEmergence) / (b.daysAfterEmergence - a.daysAfterEmergence);
        final nearer = t < 0.5 ? a : b;
        return band(a.minCm + (b.minCm - a.minCm) * t, a.maxCm + (b.maxCm - a.maxCm) * t, nearer, interpolated: true);
      }
    }
    return NoBenchmark(NoBenchmarkReason.noDataForDay, day: day, fromPlantingDate: fromPlanting);
  }

  /// Stage markers placed on dates for [p].
  List<DatedStage> stagesFor(Planting p) {
    final emerged = emergenceFor(p);
    return [
      for (final s in forCrop(p.cropId).stages)
        () {
          final base = s.basis == StageBasis.planting ? p.plantingDate : emerged;
          return DatedStage(
            s,
            base.add(Duration(days: s.fromDay)),
            s.toDay == null ? null : base.add(Duration(days: s.toDay!)),
          );
        }(),
    ];
  }

  /// Published height at maturity for [varietyName], e.g. SC 403 ~260 cm.
  MatureHeight? matureHeightFor(String cropId, String? varietyName) {
    if (varietyName == null) return null;
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'^sc\s*'), '').replaceAll(RegExp(r'[^a-z0-9]'), '');
    final want = norm(varietyName);
    for (final m in forCrop(cropId).matureHeights) {
      if (norm(m.variety) == want) return m;
    }
    return null;
  }
}

/// On track (within range), slightly behind (up to [slightlyBehindPct]% below
/// min), behind (further below), ahead (above max; usually fine).
GrowthStatus statusFor(double averageCm, double minCm, double maxCm, {double slightlyBehindPct = 20}) {
  if (averageCm > maxCm) return GrowthStatus.ahead;
  if (averageCm >= minCm) return GrowthStatus.onTrack;
  if (averageCm >= minCm * (1 - slightlyBehindPct / 100)) return GrowthStatus.slightlyBehind;
  return GrowthStatus.behind;
}
