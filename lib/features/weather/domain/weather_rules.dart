/// Typed view of `assets/data/weather_rules.json`. Pure Dart.
library;

import 'advice.dart';

class MessageTemplate {
  const MessageTemplate({required this.severity, required this.title, required this.body});

  final AdviceSeverity severity;
  final String title;
  final String body;
}

/// Month-day like "11-15", compared within a year.
class MonthDay {
  const MonthDay(this.month, this.day);

  factory MonthDay.parse(String s) {
    final p = s.split('-');
    return MonthDay(int.parse(p[0]), int.parse(p[1]));
  }

  final int month;
  final int day;

  DateTime inYear(int year) => DateTime(year, month, day);
}

class DateWindow {
  const DateWindow({this.start, this.end});

  factory DateWindow.fromJson(Map<String, dynamic> j) => DateWindow(
        start: j['start'] == null ? null : MonthDay.parse(j['start'] as String),
        end: j['end'] == null ? null : MonthDay.parse(j['end'] as String),
      );

  final MonthDay? start;
  final MonthDay? end;

  bool contains(DateTime d) {
    final s = start?.inYear(d.year);
    final e = end?.inYear(d.year);
    if (s != null && d.isBefore(s)) return false;
    if (e != null && d.isAfter(e)) return false;
    return true;
  }

  /// Whole days after the end of the window, or 0 if not yet past.
  int daysPastEnd(DateTime d) {
    final e = end?.inYear(d.year);
    if (e == null || !d.isAfter(e)) return 0;
    return d.difference(e).inDays;
  }
}

/// Per-crop settings (`crops.<id>` in the JSON). Missing keys mean "no rule".
class CropRule {
  const CropRule(this.id, this.json);

  final String id;
  final Map<String, dynamic> json;

  bool get summer => json['summer'] as bool? ?? false;
  double? get plantRainMm => (json['plant_rain_mm'] as num?)?.toDouble();
  DateWindow? get window => json['window'] == null ? null : DateWindow.fromJson(json['window'] as Map<String, dynamic>);
  String? get lateMessage => json['late_message'] as String?;
  double? get heatMaxC => (json['heat_flowering_max_c'] as num?)?.toDouble();
  String? get heatEffect => json['heat_effect'] as String?;
  double? get coldFloweringMinC => (json['cold_flowering_min_c'] as num?)?.toDouble();
  double? get coldGrowthMinC => (json['cold_growth_min_c'] as num?)?.toDouble();
  Map<String, dynamic> get planting => (json['planting'] as Map?)?.cast<String, dynamic>() ?? const {};
  num? operator [](String key) => json[key] as num?;
  Map<String, dynamic> map(String key) => (json[key] as Map?)?.cast<String, dynamic>() ?? const {};
  List<num> list(String key) => [for (final v in (json[key] as List?) ?? const []) v as num];
}

class WeatherRules {
  WeatherRules(this.json)
      : _rules = (json['rules'] as Map).cast<String, dynamic>(),
        _crops = (json['crops'] as Map).cast<String, dynamic>(),
        _messages = (json['messages'] as Map).cast<String, dynamic>(),
        _labels = ((json['labels'] as Map?) ?? const {}).cast<String, dynamic>();

  final Map<String, dynamic> json;
  final Map<String, dynamic> _rules;
  final Map<String, dynamic> _crops;
  final Map<String, dynamic> _messages;
  final Map<String, dynamic> _labels;

  int get cacheMaxAgeHours => json['cache_max_age_hours'] as int? ?? 3;
  Set<int> get seasonMonths => {for (final m in json['season_months'] as List) m as int};
  double get lowveldBelowM => ((json['altitude_bands'] as Map)['lowveld_below_m'] as num).toDouble();
  double get highveldAboveM => ((json['altitude_bands'] as Map)['highveld_above_m'] as num).toDouble();

  /// `rules.<name>` block.
  Map<String, dynamic> rule(String name) => (_rules[name] as Map).cast<String, dynamic>();
  double num_(String rule, String key) => (this.rule(rule)[key] as num).toDouble();
  int int_(String rule, String key) => (this.rule(rule)[key] as num).toInt();

  CropRule crop(String id) => CropRule(id, ((_crops[id] as Map?) ?? const {}).cast<String, dynamic>());

  MessageTemplate message(String key) {
    final m = (_messages[key] as Map).cast<String, dynamic>();
    return MessageTemplate(
      severity: AdviceSeverity.parse(m['severity'] as String),
      title: m['title'] as String,
      body: m['body'] as String,
    );
  }

  /// A plain text snippet from `messages` (e.g. "gauge_note").
  String text(String key) => _messages[key] as String? ?? '';

  String label(String key, [Map<String, Object> values = const {}]) => fill(_labels[key] as String? ?? key, values);
}

/// Replaces `{name}` placeholders.
String fill(String template, Map<String, Object> values) =>
    template.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => '${values[m[1]] ?? m[0]}');
