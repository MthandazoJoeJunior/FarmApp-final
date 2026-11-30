/// Output of the weather advice engine. Pure Dart.
library;

enum AdviceSeverity {
  good,
  watch,
  actNow;

  static AdviceSeverity parse(String s) => switch (s) {
        'good' => good,
        'watch' => watch,
        'act_now' || 'actNow' => actNow,
        _ => throw FormatException('Unknown severity "$s"'),
      };

  /// Higher is more urgent.
  int get rank => index;
}

/// One number the rule looked at, so the farmer can see why.
class AdviceData {
  const AdviceData(this.label, this.value);

  final String label;
  final String value;

  @override
  String toString() => '$label: $value';
}

class Advice {
  const Advice({
    required this.id,
    required this.title,
    required this.explanation,
    required this.severity,
    this.cropIds = const [],
    this.data = const [],
    this.usedGauge = false,
  });

  /// Message key from weather_rules.json, e.g. `plant_now`, `dry_spell`.
  final String id;
  final String title;
  final String explanation;
  final AdviceSeverity severity;
  final List<String> cropIds;
  final List<AdviceData> data;

  /// True when the farmer's own rain gauge replaced model rainfall.
  final bool usedGauge;

  @override
  String toString() => '[$severity] $id: $title — $explanation';
}

enum PlantingSignal {
  /// Weather looks right: "Plant now" (check the soil).
  plantNow,

  /// In the planting window but not yet: "Wait".
  wait,

  /// The planting window has passed recently: planting now is late.
  late,

  /// Not planting time for this crop in this area.
  outOfWindow,

  /// No planting window or rule for this crop.
  unknown,
}

class PlantingStatus {
  const PlantingStatus(this.signal, [this.advice]);

  final PlantingSignal signal;
  final Advice? advice;
}

class AdviceReport {
  const AdviceReport({required this.advice, required this.planting});

  /// Most urgent first.
  final List<Advice> advice;
  final Map<String, PlantingStatus> planting;

  Advice? get top => advice.isEmpty ? null : advice.first;

  PlantingStatus plantingFor(String cropId) => planting[cropId] ?? const PlantingStatus(PlantingSignal.unknown);
}
