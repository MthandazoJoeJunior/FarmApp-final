/// Turns a backend diagnosis into what the farmer sees: mapped problems,
/// confidence in words, overall status and follow-up questions. Pure Dart.
library;

import '../../../data/models/crop.dart';
import 'health_models.dart';

String normaliseLabel(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Provider label -> crops.json disease id (assets/data/disease_label_map.json).
class DiseaseLabelMap {
  DiseaseLabelMap(List<({String diseaseId, List<String>? crops, List<String> labels})> entries) {
    for (final e in entries) {
      for (final l in e.labels) {
        (_byLabel[normaliseLabel(l)] ??= []).add((e.diseaseId, e.crops));
      }
    }
  }

  factory DiseaseLabelMap.fromJson(Map<String, dynamic> j) => DiseaseLabelMap([
        for (final e in j['entries'] as List)
          (
            diseaseId: (e as Map)['disease_id'] as String,
            crops: e['crops'] == null ? null : [for (final c in e['crops'] as List) c as String],
            labels: [for (final l in e['labels'] as List) l as String],
          ),
      ]);

  final _byLabel = <String, List<(String, List<String>?)>>{};

  /// The disease id for [label] on [cropId], or null when unmapped.
  /// A label that is already a disease id of the crop maps to itself.
  String? diseaseIdFor(String cropId, String label, {Crop? crop}) {
    final key = normaliseLabel(label);
    for (final (id, crops) in _byLabel[key] ?? const <(String, List<String>?)>[]) {
      if (crops == null || crops.contains(cropId)) return id;
    }
    final asId = key.replaceAll(' ', '_');
    if (crop?.problem(asId) != null) return asId;
    return null;
  }
}

enum Confidence { likely, possible, unsure }

/// Probability in words: never shown as a bare percentage.
Confidence confidenceFor(double p) => p >= 0.7
    ? Confidence.likely
    : p >= 0.4
        ? Confidence.possible
        : Confidence.unsure;

/// One problem as the farmer sees it.
class RankedIssue {
  const RankedIssue({required this.issue, required this.score, this.disease});

  final HealthIssue issue;

  /// Probability after follow-up answers.
  final double score;

  /// The checked crops.json entry, or null when the label is not mapped yet.
  final Disease? disease;

  bool get mapped => disease != null;
  bool get isUnknown => issue.label.toLowerCase() == unknownLabel;
  Confidence get confidence => confidenceFor(score);

  /// Key used by follow-up questions: the disease id, or the raw label.
  String get key => disease?.id ?? issue.label.toLowerCase();
}

/// A yes/no look-alike question (assets/data/health_followups.json or the backend).
class FollowUpQuestion {
  const FollowUpQuestion({
    required this.id,
    required this.question,
    required this.between,
    this.crop,
    this.help,
    this.yesFavours,
    this.noFavours,
    this.picture,
    this.source,
  });

  factory FollowUpQuestion.fromJson(Map<String, dynamic> j) => FollowUpQuestion(
        id: j['id'] as String,
        crop: j['crop'] as String?,
        question: j['question'] as String,
        help: j['help'] as String?,
        between: [for (final b in j['between'] as List) b as String],
        yesFavours: j['yes_favours'] as String?,
        noFavours: j['no_favours'] as String?,
        picture: j['picture'] as String?,
        source: j['source'] == null ? null : SourceRef.fromJson((j['source'] as Map).cast<String, dynamic>()),
      );

  final String id;
  final String? crop;
  final String question;
  final String? help;
  final List<String> between;
  final String? yesFavours;
  final String? noFavours;

  /// Disease id whose photo is shown as an example.
  final String? picture;
  final SourceRef? source;
}

class FollowUpLibrary {
  const FollowUpLibrary({required this.questions, this.shift = 0.25, this.maxQuestions = 3});

  factory FollowUpLibrary.fromJson(Map<String, dynamic> j) => FollowUpLibrary(
        shift: (j['shift'] as num?)?.toDouble() ?? 0.25,
        maxQuestions: j['max_questions'] as int? ?? 3,
        questions: [for (final q in j['questions'] as List) FollowUpQuestion.fromJson((q as Map).cast<String, dynamic>())],
      );

  final List<FollowUpQuestion> questions;
  final double shift;
  final int maxQuestions;
}

enum HealthLevel { notPlant, healthy, watch, actNow }

/// Everything the result screen needs.
class HealthAssessment {
  const HealthAssessment({
    required this.level,
    required this.ranked,
    required this.questions,
    required this.needsExpert,
    required this.cropMatches,
  });

  final HealthLevel level;

  /// Problems, best first (healthy removed). Empty when healthy or not a plant.
  final List<RankedIssue> ranked;

  /// Follow-up questions to ask (max 3); empty when the answer is clear.
  final List<FollowUpQuestion> questions;
  final bool needsExpert;
  final bool cropMatches;

  RankedIssue? get top => ranked.isEmpty ? null : ranked.first;

  /// Put the "Talk to an expert" card first.
  bool get expertFirst => needsExpert || (top?.issue.severity == Severity.high);

  Iterable<RankedIssue> get unmapped => ranked.where((r) => !r.mapped && !r.isUnknown);
}

/// Unsure top answer, or the top two within this gap, triggers follow-up questions.
const closeGap = 0.15;

HealthAssessment assessHealth({
  required HealthDiagnosis diagnosis,
  required Crop crop,
  required DiseaseLabelMap labels,
  required FollowUpLibrary followUps,
  Map<String, bool> answers = const {},
}) {
  if (!diagnosis.isPlantVisible) {
    return const HealthAssessment(level: HealthLevel.notPlant, ranked: [], questions: [], needsExpert: false, cropMatches: true);
  }

  // Map labels to checked library entries.
  final scores = <String, RankedIssue>{};
  for (final i in diagnosis.issues) {
    if (i.label.toLowerCase() == healthyLabel) continue;
    final id = labels.diseaseIdFor(crop.id, i.label, crop: crop);
    final r = RankedIssue(issue: i, score: i.probability, disease: id == null ? null : crop.problem(id));
    final prev = scores[r.key];
    if (prev == null || prev.score < r.score) scores[r.key] = r;
  }

  // Questions: our look-alike list first, then the backend's (already label-checked).
  final keys = scores.keys.toSet();
  final local = [
    for (final q in followUps.questions)
      if ((q.crop == null || q.crop == crop.id) && q.between.where((b) => keys.contains(b) || b == unknownLabel).length >= 2 &&
          q.between.any(keys.contains))
        q,
  ];
  final remote = [
    for (final (n, f) in diagnosis.followUps.indexed)
      if ((f.yesFavours == null ? null : _keyFor(f.yesFavours!, crop, labels), f.noFavours == null ? null : _keyFor(f.noFavours!, crop, labels))
          case (final yes, final no) when yes != null || no != null)
        FollowUpQuestion(id: 'ai_$n', question: f.question, between: [?yes, ?no], yesFavours: yes, noFavours: no),
  ];
  // Skip a backend question when a checked look-alike question covers the same pair.
  bool samePair(FollowUpQuestion a, FollowUpQuestion b) =>
      a.between.toSet().containsAll(b.between) && b.between.toSet().containsAll(a.between);
  final all = [...local, for (final r in remote) if (!local.any((l) => samePair(l, r))) r];

  // Apply answers: a yes moves weight to yes_favours, a no to no_favours.
  for (final q in all) {
    final a = answers[q.id];
    if (a == null) continue;
    final up = a ? q.yesFavours : q.noFavours;
    final down = a ? q.noFavours : q.yesFavours;
    for (final b in q.between) {
      final r = scores[b];
      if (r == null) continue;
      // The favoured side goes up; the other side goes down.
      final delta = b == up ? followUps.shift : -followUps.shift;
      if (b != up && b != down && up == null) continue;
      scores[b] = RankedIssue(issue: r.issue, score: (r.score + delta).clamp(0, 1).toDouble(), disease: r.disease);
    }
  }

  final ranked = scores.values.toList()..sort((a, b) => b.score.compareTo(a.score));
  final top = ranked.isEmpty ? null : ranked.first;
  final second = ranked.length > 1 ? ranked[1] : null;

  final healthy = top == null || (diagnosis.healthyProbability >= 0.6 && top.score < 0.4);
  final level = healthy
      ? HealthLevel.healthy
      : (top.issue.severity == Severity.high || (top.score >= 0.7 && top.issue.severity == Severity.medium))
          ? HealthLevel.actNow
          : HealthLevel.watch;

  final unclear = !healthy && (top.score < 0.5 || (second != null && top.score - second.score < closeGap));
  final questions = unclear
      ? [
          for (final q in all)
            if (!answers.containsKey(q.id) && (q.between.contains(top.key) || (second != null && q.between.contains(second.key)))) q,
        ].take(followUps.maxQuestions).toList()
      : const <FollowUpQuestion>[];

  return HealthAssessment(
    level: level,
    ranked: healthy ? const [] : ranked,
    questions: questions,
    needsExpert: diagnosis.needsExpert || (top != null && !top.mapped && !healthy),
    cropMatches: diagnosis.cropMatches,
  );
}

String _keyFor(String label, Crop crop, DiseaseLabelMap labels) =>
    labels.diseaseIdFor(crop.id, label, crop: crop) ?? label.toLowerCase();
