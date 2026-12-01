/// Plantings, growth scans and measurements for the Growth check. Pure Dart.
library;

import 'dart:math' as math;

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parse(String s) => DateTime.parse(s);

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole days from [from] to [to], ignoring the time of day.
int daysBetween(DateTime from, DateTime to) =>
    (_dateOnly(to).difference(_dateOnly(from)).inHours / 24).round();

/// A crop the farmer planted in one field. Scans attach to it.
class Planting {
  const Planting({
    required this.id,
    required this.cropId,
    required this.fieldName,
    required this.plantingDate,
    this.varietyId,
    this.varietyOther,
    this.emergenceDate,
    this.areaHa,
    this.irrigated = false,
  });

  factory Planting.fromJson(Map<String, dynamic> j) => Planting(
        id: j['id'] as String,
        cropId: j['crop'] as String,
        fieldName: j['field'] as String,
        plantingDate: _parse(j['planted'] as String),
        varietyId: j['variety_id'] as String?,
        varietyOther: j['variety_other'] as String?,
        emergenceDate: j['emerged'] == null ? null : _parse(j['emerged'] as String),
        areaHa: (j['area_ha'] as num?)?.toDouble(),
        irrigated: j['irrigated'] as bool? ?? false,
      );

  final String id;
  final String cropId;

  /// From the seed catalogue (Prompt 4), or null with [varietyOther] for "other".
  final String? varietyId;
  final String? varietyOther;
  final String fieldName;
  final DateTime plantingDate;

  /// Optional but encouraged: benchmarks count from emergence.
  final DateTime? emergenceDate;
  final double? areaHa;
  final bool irrigated;

  Map<String, dynamic> toJson() => {
        'id': id,
        'crop': cropId,
        'variety_id': varietyId,
        'variety_other': varietyOther,
        'field': fieldName,
        'planted': _day(plantingDate),
        'emerged': emergenceDate == null ? null : _day(emergenceDate!),
        'area_ha': areaHa,
        'irrigated': irrigated,
      };
}

/// The object held upright next to the plant to give the photo a scale.
enum ReferenceKind {
  ruler30(30),
  a4(29.7),
  stick(null),
  custom(null);

  const ReferenceKind(this.fixedCm);

  /// Known length, or null when the farmer enters it.
  final double? fixedCm;
}

/// A point in image pixels.
class PixelPoint {
  const PixelPoint(this.x, this.y);

  factory PixelPoint.fromJson(List<dynamic> j) => PixelPoint((j[0] as num).toDouble(), (j[1] as num).toDouble());

  final double x;
  final double y;

  double distanceTo(PixelPoint o) => math.sqrt(math.pow(x - o.x, 2) + math.pow(y - o.y, 2));

  List<double> toJson() => [x, y];

  @override
  bool operator ==(Object other) => other is PixelPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// The four handles the farmer places on the photo.
class Handles {
  const Handles({required this.refBottom, required this.refTop, required this.plantBase, required this.plantTop});

  factory Handles.fromJson(Map<String, dynamic> j) => Handles(
        refBottom: PixelPoint.fromJson(j['ref_bottom'] as List),
        refTop: PixelPoint.fromJson(j['ref_top'] as List),
        plantBase: PixelPoint.fromJson(j['plant_base'] as List),
        plantTop: PixelPoint.fromJson(j['plant_top'] as List),
      );

  /// Starting positions as fractions of the image: reference on the left, plant on the right.
  factory Handles.defaults(double width, double height) => Handles(
        refBottom: PixelPoint(width * 0.3, height * 0.85),
        refTop: PixelPoint(width * 0.3, height * 0.55),
        plantBase: PixelPoint(width * 0.6, height * 0.85),
        plantTop: PixelPoint(width * 0.6, height * 0.3),
      );

  final PixelPoint refBottom;
  final PixelPoint refTop;
  final PixelPoint plantBase;
  final PixelPoint plantTop;

  double get referencePixels => refBottom.distanceTo(refTop);
  double get plantPixels => plantBase.distanceTo(plantTop);

  Handles copyWith({PixelPoint? refBottom, PixelPoint? refTop, PixelPoint? plantBase, PixelPoint? plantTop}) =>
      Handles(
        refBottom: refBottom ?? this.refBottom,
        refTop: refTop ?? this.refTop,
        plantBase: plantBase ?? this.plantBase,
        plantTop: plantTop ?? this.plantTop,
      );

  Map<String, dynamic> toJson() => {
        'ref_bottom': refBottom.toJson(),
        'ref_top': refTop.toJson(),
        'plant_base': plantBase.toJson(),
        'plant_top': plantTop.toJson(),
      };
}

/// One measured plant.
class PlantMeasurement {
  const PlantMeasurement({
    required this.heightCm,
    required this.reference,
    required this.referenceCm,
    this.handles,
    this.photoPath,
    this.imageWidth,
    this.imageHeight,
    this.leafCount,
    this.autoPlaced = false,
  });

  factory PlantMeasurement.fromJson(Map<String, dynamic> j) => PlantMeasurement(
        heightCm: (j['height_cm'] as num).toDouble(),
        reference: ReferenceKind.values.byName(j['reference'] as String),
        referenceCm: (j['reference_cm'] as num).toDouble(),
        handles: j['handles'] == null ? null : Handles.fromJson((j['handles'] as Map).cast<String, dynamic>()),
        photoPath: j['photo'] as String?,
        imageWidth: j['w'] as int?,
        imageHeight: j['h'] as int?,
        leafCount: j['leaves'] as int?,
        autoPlaced: j['auto'] as bool? ?? false,
      );

  final double heightCm;
  final ReferenceKind reference;
  final double referenceCm;
  final Handles? handles;

  /// Stored compressed JPEG on the phone (GPS removed).
  final String? photoPath;
  final int? imageWidth;
  final int? imageHeight;
  final int? leafCount;

  /// True when the handles started from the online suggestion.
  final bool autoPlaced;

  Map<String, dynamic> toJson() => {
        'height_cm': heightCm,
        'reference': reference.name,
        'reference_cm': referenceCm,
        'handles': handles?.toJson(),
        'photo': photoPath,
        'w': imageWidth,
        'h': imageHeight,
        'leaves': leafCount,
        'auto': autoPlaced,
      };
}

enum GrowthStatus { onTrack, slightlyBehind, behind, ahead, noBenchmark }

/// Survey answers: a `String` (single choice), a `List<String>` (multi) or a `num`.
typedef SurveyAnswers = Map<String, Object>;

/// One growth check: the plants measured on a day, the result, and the survey.
class GrowthScan {
  const GrowthScan({
    required this.id,
    required this.plantingId,
    required this.date,
    required this.plants,
    required this.status,
    this.expectedMinCm,
    this.expectedMaxCm,
    this.day,
    this.fromPlantingDate = false,
    this.answers = const {},
    this.surveyStep = 0,
    this.surveyDone = false,
    this.causes = const [],
  });

  factory GrowthScan.fromJson(Map<String, dynamic> j) => GrowthScan(
        id: j['id'] as String,
        plantingId: j['planting'] as String,
        date: _parse(j['date'] as String),
        plants: [for (final p in j['plants'] as List) PlantMeasurement.fromJson((p as Map).cast<String, dynamic>())],
        status: GrowthStatus.values.byName(j['status'] as String),
        expectedMinCm: (j['min_cm'] as num?)?.toDouble(),
        expectedMaxCm: (j['max_cm'] as num?)?.toDouble(),
        day: j['day'] as int?,
        fromPlantingDate: j['from_planting'] as bool? ?? false,
        answers: {
          for (final e in ((j['answers'] as Map?) ?? const {}).entries)
            e.key as String: e.value is List ? [for (final v in e.value as List) v as String] : e.value as Object,
        },
        surveyStep: j['survey_step'] as int? ?? 0,
        surveyDone: j['survey_done'] as bool? ?? false,
        causes: [for (final c in (j['causes'] as List?) ?? const []) c as String],
      );

  final String id;
  final String plantingId;
  final DateTime date;
  final List<PlantMeasurement> plants;
  final GrowthStatus status;
  final double? expectedMinCm;
  final double? expectedMaxCm;

  /// Days after emergence (or estimated from planting) on [date].
  final int? day;
  final bool fromPlantingDate;
  final SurveyAnswers answers;

  /// Survey screen to resume at, when the farmer saved and left.
  final int surveyStep;
  final bool surveyDone;

  /// Rule ids of the likely causes shown, best first.
  final List<String> causes;

  double get averageCm => averageHeight([for (final p in plants) p.heightCm]);

  bool get needsSurvey => status == GrowthStatus.slightlyBehind || status == GrowthStatus.behind;

  GrowthScan copyWith({SurveyAnswers? answers, int? surveyStep, bool? surveyDone, List<String>? causes}) => GrowthScan(
        id: id,
        plantingId: plantingId,
        date: date,
        plants: plants,
        status: status,
        expectedMinCm: expectedMinCm,
        expectedMaxCm: expectedMaxCm,
        day: day,
        fromPlantingDate: fromPlantingDate,
        answers: answers ?? this.answers,
        surveyStep: surveyStep ?? this.surveyStep,
        surveyDone: surveyDone ?? this.surveyDone,
        causes: causes ?? this.causes,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'planting': plantingId,
        'date': date.toIso8601String(),
        'plants': [for (final p in plants) p.toJson()],
        'status': status.name,
        'min_cm': expectedMinCm,
        'max_cm': expectedMaxCm,
        'day': day,
        'from_planting': fromPlantingDate,
        'answers': answers,
        'survey_step': surveyStep,
        'survey_done': surveyDone,
        'causes': causes,
      };
}

/// Mean of [heights]; 0 when empty.
double averageHeight(List<double> heights) =>
    heights.isEmpty ? 0 : heights.reduce((a, b) => a + b) / heights.length;
