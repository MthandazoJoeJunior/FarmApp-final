/// FAQ (assets/data/faq.json) and useful links (assets/data/links.json). Pure Dart.
library;

import '../../data/models/crop.dart' show SourceRef;

class FaqEntry {
  const FaqEntry({
    required this.id,
    required this.question,
    required this.answer,
    this.tags = const [],
    this.cropId,
    this.route,
    this.source,
    this.origin,
  });

  factory FaqEntry.fromJson(Map<String, dynamic> j) => FaqEntry(
        id: j['id'] as String,
        question: j['question'] as String,
        answer: j['answer'] as String,
        tags: [for (final t in (j['tags'] as List?) ?? const []) t as String],
        cropId: j['crop'] as String?,
        route: j['route'] as String?,
        source: j['source'] == null ? null : SourceRef.fromJson((j['source'] as Map).cast<String, dynamic>()),
        origin: j['origin'] as String?,
      );

  final String id;
  final String question;
  final String answer;
  final List<String> tags;
  final String? cropId;

  /// In-app link, e.g. /crops/maize.
  final String? route;
  final SourceRef? source;

  /// original_app, docs or app.
  final String? origin;
}

class FaqCatalog {
  const FaqCatalog(this.entries);

  factory FaqCatalog.fromJson(Map<String, dynamic> j) =>
      FaqCatalog([for (final e in j['entries'] as List) FaqEntry.fromJson((e as Map).cast<String, dynamic>())]);

  final List<FaqEntry> entries;
}

/// One seed company's official pages; null slots were not found.
class CompanyLinks {
  const CompanyLinks({required this.id, required this.name, this.buyOnline, this.videos, this.contact, this.note});

  factory CompanyLinks.fromJson(Map<String, dynamic> j) => CompanyLinks(
        id: j['id'] as String,
        name: j['name'] as String,
        buyOnline: j['buy_online'] as String?,
        videos: j['videos'] as String?,
        contact: j['contact'] as String?,
        note: j['note'] as String?,
      );

  final String id;
  final String name;
  final String? buyOnline;
  final String? videos;
  final String? contact;
  final String? note;
}

class UsefulLinks {
  const UsefulLinks(this.companies);

  /// Sorted by name so no company is favoured.
  factory UsefulLinks.fromJson(Map<String, dynamic> j) => UsefulLinks([
        for (final c in j['seed_companies'] as List) CompanyLinks.fromJson((c as Map).cast<String, dynamic>()),
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));

  final List<CompanyLinks> companies;
}
