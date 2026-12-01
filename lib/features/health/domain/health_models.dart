/// Health check results and scans. Pure Dart.
library;

enum Severity { low, medium, high }

Severity _severity(Object? s) => switch (s) {
      'high' => Severity.high,
      'medium' => Severity.medium,
      _ => Severity.low,
    };

double _prob(Object? v) => ((v as num?)?.toDouble() ?? 0).clamp(0, 1).toDouble();

/// Labels the AI may always use besides the provider's candidates.
const healthyLabel = 'healthy';
const unknownLabel = 'unknown';

/// One possible problem from the backend (provider + vision model).
class HealthIssue {
  const HealthIssue({
    required this.label,
    required this.probability,
    this.providerId,
    this.severity = Severity.low,
    this.visibleSigns,
    this.explanationPlain,
  });

  factory HealthIssue.fromJson(Map<String, dynamic> j) => HealthIssue(
        label: (j['label'] as String? ?? '').trim(),
        providerId: j['provider_id'] as String?,
        probability: _prob(j['probability']),
        severity: _severity(j['severity']),
        visibleSigns: j['visible_signs'] as String?,
        explanationPlain: j['explanation_plain'] as String?,
      );

  final String label;
  final String? providerId;
  final double probability;
  final Severity severity;
  final String? visibleSigns;
  final String? explanationPlain;

  HealthIssue withProbability(double p) => HealthIssue(
        label: label,
        providerId: providerId,
        probability: p.clamp(0, 1).toDouble(),
        severity: severity,
        visibleSigns: visibleSigns,
        explanationPlain: explanationPlain,
      );

  Map<String, dynamic> toJson() => {
        'label': label,
        'provider_id': providerId,
        'probability': probability,
        'severity': severity.name,
        'visible_signs': visibleSigns,
        'explanation_plain': explanationPlain,
      };
}

/// A yes/no question from the backend. It may only point at labels it returned.
class AiFollowUp {
  const AiFollowUp({required this.question, this.yesFavours, this.noFavours});

  factory AiFollowUp.fromJson(Object? j) => j is String
      ? AiFollowUp(question: j)
      : AiFollowUp(
          question: (j as Map)['question'] as String,
          yesFavours: j['yes_favours'] as String?,
          noFavours: j['no_favours'] as String?,
        );

  final String question;
  final String? yesFavours;
  final String? noFavours;

  Map<String, dynamic> toJson() => {'question': question, 'yes_favours': yesFavours, 'no_favours': noFavours};
}

/// The backend's answer for `POST /v1/vision/health`, after the app checked it.
class HealthDiagnosis {
  const HealthDiagnosis({
    required this.isPlantVisible,
    required this.cropMatches,
    required this.healthyProbability,
    required this.issues,
    this.candidates = const [],
    this.followUps = const [],
    this.needsExpert = false,
    this.rejectedLabels = const [],
    this.demo = false,
  });

  /// Parses and checks the response. Issues whose label is not one of the
  /// provider's [candidates] (or "healthy"/"unknown") are dropped: the vision
  /// model may re-rank but never invent labels. Dropped labels are kept in
  /// [rejectedLabels] for review.
  factory HealthDiagnosis.fromJson(Map<String, dynamic> j) {
    final candidates = [
      for (final c in (j['candidates'] as List?) ?? const [])
        c is Map ? (c['label'] as String).trim() : (c as String).trim(),
    ];
    final allowed = {for (final c in candidates) c.toLowerCase(), healthyLabel, unknownLabel};
    final issues = <HealthIssue>[];
    final rejected = <String>[];
    for (final i in (j['issues'] as List?) ?? const []) {
      final issue = HealthIssue.fromJson((i as Map).cast<String, dynamic>());
      if (issue.label.isEmpty) continue;
      if (candidates.isNotEmpty && !allowed.contains(issue.label.toLowerCase())) {
        rejected.add(issue.label);
      } else {
        issues.add(issue);
      }
    }
    bool ok(String? l) => l == null || allowed.contains(l.toLowerCase()) || candidates.isEmpty;
    return HealthDiagnosis(
      isPlantVisible: j['is_plant_visible'] as bool? ?? false,
      cropMatches: j['crop_matches'] as bool? ?? true,
      healthyProbability: _prob(j['healthy_probability']),
      issues: issues,
      candidates: candidates,
      followUps: [
        for (final f in (j['follow_up_questions'] as List?) ?? const [])
          if (AiFollowUp.fromJson(f) case final q when ok(q.yesFavours) && ok(q.noFavours)) q,
      ].take(3).toList(),
      needsExpert: j['needs_expert'] as bool? ?? false,
      rejectedLabels: [...rejected, for (final r in (j['rejected_labels'] as List?) ?? const []) r as String],
      demo: j['mock'] as bool? ?? false,
    );
  }

  final bool isPlantVisible;
  final bool cropMatches;
  final double healthyProbability;
  final List<HealthIssue> issues;

  /// Provider labels the vision model was allowed to choose from.
  final List<String> candidates;
  final List<AiFollowUp> followUps;
  final bool needsExpert;
  final List<String> rejectedLabels;

  /// True for the mocked backend: the screen says it is a demo result.
  final bool demo;

  Map<String, dynamic> toJson() => {
        'mock': demo,
        'is_plant_visible': isPlantVisible,
        'crop_matches': cropMatches,
        'healthy_probability': healthyProbability,
        'issues': [for (final i in issues) i.toJson()],
        'candidates': candidates,
        'follow_up_questions': [for (final f in followUps) f.toJson()],
        'needs_expert': needsExpert,
        'rejected_labels': rejectedLabels,
      };
}

enum HealthScanState { queued, done, failed }

enum FeedbackVerdict { right, wrong, expertSaid }

class HealthFeedback {
  const HealthFeedback({required this.verdict, required this.at, this.expertLabel, this.keepPhotos = false});

  factory HealthFeedback.fromJson(Map<String, dynamic> j) => HealthFeedback(
        verdict: FeedbackVerdict.values.byName(j['verdict'] as String),
        at: DateTime.parse(j['at'] as String),
        expertLabel: j['expert_label'] as String?,
        keepPhotos: j['keep_photos'] as bool? ?? false,
      );

  final FeedbackVerdict verdict;
  final DateTime at;

  /// "An expert said it was ___".
  final String? expertLabel;

  /// The farmer agreed that Easy Farm may keep the photos on the server.
  final bool keepPhotos;

  Map<String, dynamic> toJson() =>
      {'verdict': verdict.name, 'at': at.toIso8601String(), 'expert_label': expertLabel, 'keep_photos': keepPhotos};
}

/// One Health check: photos, context, the backend result and the farmer's answers.
class HealthScan {
  const HealthScan({
    required this.id,
    required this.cropId,
    required this.date,
    required this.photoPaths,
    required this.state,
    this.plantingId,
    this.regionId,
    this.growthStage,
    this.weatherSummary,
    this.diagnosis,
    this.followUpAnswers = const {},
    this.feedback,
    this.feedbackSent = false,
    this.plantPhotoIndex,
    this.failure,
  });

  factory HealthScan.fromJson(Map<String, dynamic> j) => HealthScan(
        id: j['id'] as String,
        cropId: j['crop'] as String,
        date: DateTime.parse(j['date'] as String),
        photoPaths: [for (final p in j['photos'] as List) p as String],
        state: HealthScanState.values.byName(j['state'] as String),
        plantingId: j['planting'] as String?,
        regionId: j['region'] as String?,
        growthStage: j['growth_stage'] as String?,
        weatherSummary: j['weather'] as String?,
        diagnosis: j['diagnosis'] == null
            ? null
            : HealthDiagnosis.fromJson((j['diagnosis'] as Map).cast<String, dynamic>()),
        followUpAnswers: {
          for (final e in ((j['follow_up_answers'] as Map?) ?? const {}).entries) e.key as String: e.value as bool,
        },
        feedback: j['feedback'] == null ? null : HealthFeedback.fromJson((j['feedback'] as Map).cast<String, dynamic>()),
        feedbackSent: j['feedback_sent'] as bool? ?? false,
        plantPhotoIndex: j['plant_photo'] as int?,
        failure: j['failure'] as String?,
      );

  final String id;
  final String cropId;
  final DateTime date;

  /// Stored on the phone (EXIF/GPS removed). First = close-up of the worst leaf.
  final List<String> photoPaths;
  final HealthScanState state;
  final String? plantingId;
  final String? regionId;
  final String? growthStage;
  final String? weatherSummary;
  final HealthDiagnosis? diagnosis;

  /// Follow-up question id -> yes (true) / no (false).
  final Map<String, bool> followUpAnswers;
  final HealthFeedback? feedback;
  final bool feedbackSent;

  /// Index in [photoPaths] of the whole-plant photo, if one was taken
  /// (it can also be used for the Growth check).
  final int? plantPhotoIndex;

  /// Why the check failed, in the server's plain words (e.g. daily limit reached).
  final String? failure;

  HealthScan copyWith({
    HealthScanState? state,
    HealthDiagnosis? diagnosis,
    Map<String, bool>? followUpAnswers,
    HealthFeedback? feedback,
    bool? feedbackSent,
    String? failure,
  }) =>
      HealthScan(
        id: id,
        cropId: cropId,
        date: date,
        photoPaths: photoPaths,
        state: state ?? this.state,
        plantingId: plantingId,
        regionId: regionId,
        growthStage: growthStage,
        weatherSummary: weatherSummary,
        diagnosis: diagnosis ?? this.diagnosis,
        followUpAnswers: followUpAnswers ?? this.followUpAnswers,
        feedback: feedback ?? this.feedback,
        feedbackSent: feedbackSent ?? this.feedbackSent,
        plantPhotoIndex: plantPhotoIndex,
        failure: failure ?? this.failure,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'crop': cropId,
        'date': date.toIso8601String(),
        'photos': photoPaths,
        'state': state.name,
        'planting': plantingId,
        'region': regionId,
        'growth_stage': growthStage,
        'weather': weatherSummary,
        'diagnosis': diagnosis?.toJson(),
        'follow_up_answers': followUpAnswers,
        'feedback': feedback?.toJson(),
        'feedback_sent': feedbackSent,
        'plant_photo': plantPhotoIndex,
        'failure': failure,
      };
}
