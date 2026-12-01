/// Growth check survey and diagnosis rules, from `assets/data/growth_rules.json`. Pure Dart.
library;

import '../../../data/models/crop.dart' show SourceRef;
import 'growth_models.dart';
import 'height.dart';

List<String>? _strings(Object? j) => j == null ? null : [for (final s in j as List) s as String];

// ------------------------------------------------------------------ survey

class SurveyOption {
  const SurveyOption({required this.id, required this.label, this.crops});

  factory SurveyOption.fromJson(Map<String, dynamic> j) =>
      SurveyOption(id: j['id'] as String, label: j['label'] as String, crops: _strings(j['crops']));

  final String id;
  final String label;

  /// Shown only for these crops; null = all crops.
  final List<String>? crops;

  bool appliesTo(String cropId) => crops == null || crops!.contains(cropId);
}

enum SurveyFieldType { single, multi, number }

class SurveyField {
  const SurveyField({required this.id, required this.type, this.label, this.unit, this.options = const []});

  factory SurveyField.fromJson(Map<String, dynamic> j) => SurveyField(
        id: j['id'] as String,
        type: SurveyFieldType.values.byName(j['type'] as String),
        label: j['label'] as String?,
        unit: j['unit'] as String?,
        options: [
          for (final o in (j['options'] as List?) ?? const []) SurveyOption.fromJson((o as Map).cast<String, dynamic>()),
        ],
      );

  final String id;
  final SurveyFieldType type;
  final String? label;
  final String? unit;
  final List<SurveyOption> options;

  List<SurveyOption> optionsFor(String cropId) => [for (final o in options) if (o.appliesTo(cropId)) o];
}

/// One survey screen (one question, sometimes with a follow-up field).
class SurveyQuestion {
  const SurveyQuestion({required this.id, required this.title, required this.fields, this.help, this.crops});

  factory SurveyQuestion.fromJson(Map<String, dynamic> j) => SurveyQuestion(
        id: j['id'] as String,
        title: j['title'] as String,
        help: j['help'] as String?,
        crops: _strings(j['crops']),
        fields: [for (final f in j['fields'] as List) SurveyField.fromJson((f as Map).cast<String, dynamic>())],
      );

  final String id;
  final String title;
  final String? help;
  final List<String>? crops;
  final List<SurveyField> fields;

  bool appliesTo(String cropId) => crops == null || crops!.contains(cropId);
}

// --------------------------------------------------------------- conditions

/// A test on the facts. A missing fact never matches.
sealed class Condition {
  const Condition();

  factory Condition.fromJson(Map<String, dynamic> j) {
    if (j['all'] case final List all) return AllOf([for (final c in all) Condition.fromJson((c as Map).cast())]);
    if (j['any'] case final List any) return AnyOf([for (final c in any) Condition.fromJson((c as Map).cast())]);
    if (j['not'] case final Map not) return Not(Condition.fromJson(not.cast()));
    final fact = j['fact'] as String;
    for (final op in const ['equals', 'in', 'has_any', 'gt', 'gte', 'lt', 'lte', 'is']) {
      if (j.containsKey(op)) return FactTest(fact, op, j[op]);
    }
    throw FormatException('Condition on "$fact" has no known operator: $j');
  }

  bool test(Map<String, Object?> facts);
}

class AllOf extends Condition {
  const AllOf(this.conditions);
  final List<Condition> conditions;
  @override
  bool test(Map<String, Object?> facts) => conditions.every((c) => c.test(facts));
}

class AnyOf extends Condition {
  const AnyOf(this.conditions);
  final List<Condition> conditions;
  @override
  bool test(Map<String, Object?> facts) => conditions.any((c) => c.test(facts));
}

class Not extends Condition {
  const Not(this.condition);
  final Condition condition;
  @override
  bool test(Map<String, Object?> facts) => !condition.test(facts);
}

class FactTest extends Condition {
  const FactTest(this.fact, this.op, this.value);

  final String fact;
  final String op;
  final Object? value;

  @override
  bool test(Map<String, Object?> facts) {
    final v = facts[fact];
    if (v == null) return false;
    return switch (op) {
      'equals' => v == value,
      'is' => v == value,
      'in' => (value as List).contains(v),
      'has_any' => v is List && (value as List).any(v.contains),
      'gt' => v is num && v > (value as num),
      'gte' => v is num && v >= (value as num),
      'lt' => v is num && v < (value as num),
      'lte' => v is num && v <= (value as num),
      _ => false,
    };
  }
}

// -------------------------------------------------------------------- rules

enum Urgency { now, soon, nextSeason }

/// Where a cause's buttons can take the farmer.
enum CauseLink { guide, healthCheck, soilLime, weather }

CauseLink _link(String s) => switch (s) {
      'guide' => CauseLink.guide,
      'health_check' => CauseLink.healthCheck,
      'soil_lime' => CauseLink.soilLime,
      'weather' => CauseLink.weather,
      _ => throw FormatException('Unknown link "$s"'),
    };

class GrowthRule {
  const GrowthRule({
    required this.id,
    required this.group,
    required this.weight,
    required this.urgency,
    required this.when,
    required this.cause,
    required this.why,
    required this.doNow,
    required this.nextSeason,
    this.doNowLate,
    this.crops,
    this.links = const [],
    this.sources = const [],
    this.needsReview = true,
  });

  factory GrowthRule.fromJson(Map<String, dynamic> j) => GrowthRule(
        id: j['id'] as String,
        group: j['group'] as String? ?? j['id'] as String,
        weight: (j['weight'] as num).toDouble(),
        urgency: switch (j['urgency']) {
          'now' => Urgency.now,
          'soon' => Urgency.soon,
          _ => Urgency.nextSeason,
        },
        crops: _strings(j['crops']),
        when: Condition.fromJson((j['when'] as Map).cast<String, dynamic>()),
        cause: j['cause'] as String,
        why: j['why'] as String,
        doNow: j['do_now'] as String,
        doNowLate: j['do_now_late'] as String?,
        nextSeason: j['next_season'] as String,
        links: [for (final l in (j['links'] as List?) ?? const []) _link(l as String)],
        sources: [
          for (final s in (j['sources'] as List?) ?? const []) SourceRef.fromJson((s as Map).cast<String, dynamic>()),
        ],
        // Every rule is a starting point until an agronomist signs it off.
        needsReview: j['needs_agronomist_review'] as bool? ?? true,
      );

  final String id;

  /// Only the strongest rule per group is shown (e.g. one nitrogen cause).
  final String group;
  final double weight;
  final Urgency urgency;
  final List<String>? crops;
  final Condition when;
  final String cause;
  final String why;
  final String doNow;

  /// Used instead of [doNow] when the crop is past its planting window.
  final String? doNowLate;
  final String nextSeason;
  final List<CauseLink> links;
  final List<SourceRef> sources;
  final bool needsReview;

  bool appliesTo(String cropId) => crops == null || crops!.contains(cropId);
}

/// A likely cause, with its text filled in for this scan.
class Diagnosis {
  const Diagnosis({required this.rule, required this.why, required this.doNow, required this.nextSeason});

  final GrowthRule rule;
  final String why;
  final String doNow;
  final String nextSeason;
}

String _fmt(Object? v) {
  if (v is num) {
    final n = v.round().toString();
    return n.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  }
  return '$v';
}

String fillTemplate(String text, Map<String, Object?> facts) =>
    text.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => facts.containsKey(m[1]) ? _fmt(facts[m[1]]) : m[0]!);

class GrowthRules {
  const GrowthRules({required this.maxCauses, required this.survey, required this.rules});

  factory GrowthRules.fromJson(Map<String, dynamic> j) => GrowthRules(
        maxCauses: j['max_causes'] as int? ?? 3,
        survey: [for (final q in j['survey'] as List) SurveyQuestion.fromJson((q as Map).cast<String, dynamic>())],
        rules: [for (final r in j['rules'] as List) GrowthRule.fromJson((r as Map).cast<String, dynamic>())],
      );

  final int maxCauses;
  final List<SurveyQuestion> survey;
  final List<GrowthRule> rules;

  GrowthRule? byId(String id) {
    for (final r in rules) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Survey screens for a crop, in order.
  List<SurveyQuestion> surveyFor(String cropId) => [for (final q in survey) if (q.appliesTo(cropId)) q];

  /// Every matching rule for [facts] (`crop` must be set), strongest first.
  List<GrowthRule> matching(Map<String, Object?> facts) {
    final crop = facts['crop'] as String;
    final hits = [for (final r in rules) if (r.appliesTo(crop) && r.when.test(facts)) r];
    // Stable sort: equal weights keep file order.
    final indexed = hits.asMap().entries.toList()
      ..sort((a, b) {
        final w = b.value.weight.compareTo(a.value.weight);
        return w != 0 ? w : a.key.compareTo(b.key);
      });
    return [for (final e in indexed) e.value];
  }

  /// The top [maxCauses] likely causes, one per group, best first.
  List<Diagnosis> diagnose(Map<String, Object?> facts) {
    final seen = <String>{};
    final out = <Diagnosis>[];
    final late = facts['in_planting_window'] == false;
    for (final r in matching(facts)) {
      if (!seen.add(r.group)) continue;
      out.add(Diagnosis(
        rule: r,
        why: fillTemplate(r.why, facts),
        doNow: fillTemplate(late && r.doNowLate != null ? r.doNowLate! : r.doNow, facts),
        nextSeason: fillTemplate(r.nextSeason, facts),
      ));
      if (out.length == maxCauses) break;
    }
    return out;
  }
}

/// Everything the rules can test: the survey answers plus what the app knows.
Map<String, Object?> growthFacts({
  required String cropId,
  required SurveyAnswers answers,
  required GrowthStatus status,
  int? daysAfterEmergence,
  bool? drySpell,
  String? soilType,
  bool? irrigated,
  double? targetPopulationMin,
  bool? inPlantingWindow,
}) {
  final facts = <String, Object?>{
    ...answers,
    'crop': cropId,
    'status': switch (status) {
      GrowthStatus.onTrack => 'on_track',
      GrowthStatus.slightlyBehind => 'slightly_behind',
      GrowthStatus.behind => 'behind',
      GrowthStatus.ahead => 'ahead',
      GrowthStatus.noBenchmark => 'no_benchmark',
    },
    'days_after_emergence': daysAfterEmergence,
    'weeks_after_emergence': daysAfterEmergence == null ? null : daysAfterEmergence / 7,
    'dry_spell': drySpell,
    'soil_type': soilType,
    'irrigated': irrigated,
    'in_planting_window': inPlantingWindow,
    'target_population_min': targetPopulationMin,
  };
  final count = answers['count_10m'];
  final spacing = answers['row_spacing_cm'];
  if (count is num && spacing is num) {
    final pop = plantsPerHa(count: count, rowSpacingCm: spacing);
    facts['population_per_ha'] = pop;
    if (pop != null && targetPopulationMin != null && targetPopulationMin > 0) {
      facts['population_ratio'] = pop / targetPopulationMin;
    }
  }
  return facts;
}
