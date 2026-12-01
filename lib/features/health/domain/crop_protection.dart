/// Chemical options from the Farmers Guide tables (assets/data/crop_protection.json). Pure Dart.
library;

class ProtectionOption {
  const ProtectionOption({
    required this.crop,
    required this.problemId,
    required this.activeIngredient,
    required this.sourceFile,
    required this.sourcePage,
    this.exampleTradeNames = const [],
    this.timingNote,
    this.harvestIntervalDays,
    this.registrationConfirmed = false,
    this.doNotShow = false,
  });

  factory ProtectionOption.fromJson(Map<String, dynamic> j) => ProtectionOption(
        crop: j['crop'] as String,
        problemId: j['problem_id'] as String,
        activeIngredient: j['active_ingredient'] as String,
        exampleTradeNames: [for (final t in (j['example_trade_names'] as List?) ?? const []) t as String],
        timingNote: j['timing_note'] as String?,
        harvestIntervalDays: j['harvest_interval_days'] as int?,
        sourceFile: j['source_file'] as String,
        sourcePage: j['source_page'] as int,
        registrationConfirmed: j['registration_confirmed'] as bool? ?? false,
        doNotShow: j['do_not_show'] as bool? ?? false,
      );

  final String crop;
  final String problemId;
  final String activeIngredient;
  final List<String> exampleTradeNames;
  final String? timingNote;
  final int? harvestIntervalDays;
  final String sourceFile;
  final int sourcePage;

  /// Set by an agronomist; only then are trade names shown.
  final bool registrationConfirmed;

  /// Hidden completely (e.g. endosulfan, benomyl) until reviewed.
  final bool doNotShow;

  /// Trade names the farmer may see: none unless registration is confirmed.
  List<String> get visibleTradeNames => registrationConfirmed ? exampleTradeNames : const [];
}

class CropProtection {
  const CropProtection({required this.safetyRules, required this.options});

  factory CropProtection.fromJson(Map<String, dynamic> j) => CropProtection(
        safetyRules: [for (final r in j['safety_rules'] as List) r as String],
        options: [for (final e in j['entries'] as List) ProtectionOption.fromJson((e as Map).cast<String, dynamic>())],
      );

  final List<String> safetyRules;
  final List<ProtectionOption> options;

  /// Options the app may show for a problem (hidden ones removed). Falls back
  /// to the group entry (e.g. a single ear rot -> cob rots).
  List<ProtectionOption> forProblem(String cropId, String problemId, {String? partOf}) {
    List<ProtectionOption> pick(String id) =>
        [for (final o in options) if (o.crop == cropId && o.problemId == id && !o.doNotShow) o];
    final own = pick(problemId);
    return own.isNotEmpty || partOf == null ? own : pick(partOf);
  }
}
