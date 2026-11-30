/// Decides which (if any) weather notification to send. Pure Dart.
library;

import 'advice.dart';

class AlertState {
  const AlertState({this.lastSentDay, this.signals = const {}, this.sentEvents = const {}});

  factory AlertState.fromJson(Map<String, dynamic> j) => AlertState(
        lastSentDay: j['last_sent_day'] as String?,
        signals: {for (final e in ((j['signals'] as Map?) ?? const {}).entries) e.key as String: e.value as String},
        sentEvents: {for (final e in (j['sent_events'] as List?) ?? const []) e as String},
      );

  /// yyyy-mm-dd of the last notification (max one per day).
  final String? lastSentDay;

  /// Last planting signal per followed crop, to notice the change to "plant now".
  final Map<String, String> signals;

  /// Warnings already sent, so the same dry spell is not repeated.
  final Set<String> sentEvents;

  Map<String, dynamic> toJson() => {
        'last_sent_day': lastSentDay,
        'signals': signals,
        'sent_events': sentEvents.take(50).toList(),
      };
}

class AlertDecision {
  const AlertDecision(this.state, [this.advice]);

  final AlertState state;

  /// The advice to notify about, or null for none.
  final Advice? advice;
}

/// One notification per day at most: planting signal turning to "plant now"
/// for a followed crop first, then a new dry-spell or heavy-rain warning.
AlertDecision decideAlert({
  required AdviceReport report,
  required Set<String> followedCrops,
  required AlertState previous,
  required DateTime now,
}) {
  final day = '${now.year}-${now.month}-${now.day}';
  final signals = {
    for (final id in followedCrops) id: report.plantingFor(id).signal.name,
  };

  Advice? pick;
  String? event;
  for (final id in followedCrops) {
    final status = report.plantingFor(id);
    final before = previous.signals[id];
    if (status.signal == PlantingSignal.plantNow && before != PlantingSignal.plantNow.name && status.advice != null) {
      pick = status.advice;
      event = 'plant:$id:$day';
      break;
    }
  }
  if (pick == null) {
    for (final a in report.advice) {
      if (a.id != 'dry_spell' && a.id != 'heavy_rain') continue;
      // Same warning text = same event (the date is in the sentence).
      final key = '${a.id}:${a.explanation.hashCode}';
      if (!previous.sentEvents.contains(key)) {
        pick = a;
        event = key;
        break;
      }
    }
  }

  final canSend = previous.lastSentDay != day;
  if (pick == null || !canSend) {
    return AlertDecision(AlertState(lastSentDay: previous.lastSentDay, signals: signals, sentEvents: previous.sentEvents));
  }
  return AlertDecision(
    AlertState(lastSentDay: day, signals: signals, sentEvents: {event!, ...previous.sentEvents}),
    pick,
  );
}
