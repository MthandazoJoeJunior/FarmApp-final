/// Offline symptom checker: pick what you see, get matching problems from
/// crops.json. Works without internet. Pure Dart.
library;

import '../../../data/models/crop.dart';

class Symptom {
  const Symptom({required this.id, required this.group, required this.label});

  factory Symptom.fromJson(Map<String, dynamic> j) =>
      Symptom(id: j['id'] as String, group: j['group'] as String, label: j['label'] as String);

  final String id;
  final String group;
  final String label;
}

class SymptomCatalog {
  const SymptomCatalog({required this.groups, required this.symptoms});

  factory SymptomCatalog.fromJson(Map<String, dynamic> j) => SymptomCatalog(
        groups: {for (final g in j['groups'] as List) (g as Map)['id'] as String: g['label'] as String},
        symptoms: [for (final s in j['symptoms'] as List) Symptom.fromJson((s as Map).cast<String, dynamic>())],
      );

  /// Group id -> label, in display order.
  final Map<String, String> groups;
  final List<Symptom> symptoms;

  /// Symptoms that at least one problem of [crop] has.
  List<Symptom> forCrop(Crop crop) {
    final used = {for (final d in crop.problems) ...d.symptomTags};
    return [for (final s in symptoms) if (used.contains(s.id)) s];
  }
}

class SymptomMatch {
  const SymptomMatch(this.disease, this.matched);

  final Disease disease;
  final int matched;

  /// Share of this problem's own symptoms that were picked.
  double get coverage => disease.symptomTags.isEmpty ? 0 : matched / disease.symptomTags.length;
}

/// Problems sharing at least one picked symptom: most matches first, then the
/// one whose symptoms are best covered.
List<SymptomMatch> matchSymptoms(Crop crop, Set<String> picked) {
  final out = <SymptomMatch>[
    for (final d in crop.problems)
      if (d.symptomTags.where(picked.contains).length case final m when m > 0) SymptomMatch(d, m),
  ];
  out.sort((a, b) {
    final c = b.matched.compareTo(a.matched);
    return c != 0 ? c : b.coverage.compareTo(a.coverage);
  });
  return out;
}
