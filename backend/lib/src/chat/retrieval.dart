import 'dart:math' as math;

/// One searchable piece of Easy Farm content or of a source PDF.
class Doc {
  const Doc({required this.id, required this.title, required this.text, this.cropId, this.source});

  /// e.g. `crops:maize.top_dressing`, `faq:soya_inoculate`, `pdf:Seedco.pdf#p17`.
  final String id;
  final String title;
  final String text;
  final String? cropId;

  /// "Seed Co Maize Growers Guide, p. 17" when the text comes from a document.
  final String? source;
}

const _stop = {
  'a', 'an', 'and', 'are', 'at', 'be', 'can', 'do', 'does', 'for', 'from', 'how', 'i', 'in', 'is', 'it', 'my',
  'of', 'on', 'or', 'should', 'the', 'to', 'what', 'when', 'where', 'which', 'who', 'why', 'will', 'with', 'you',
  'your', 'much', 'many', 'me', 'this', 'that', 'there', 'about', 'if', 'goes', 'go', 'put', 'get',
};

List<String> terms(String text) => [
      for (final w in text.toLowerCase().split(RegExp(r'[^a-z0-9]+')))
        if (w.length > 1 && !_stop.contains(w)) _stem(w),
    ];

String _stem(String w) {
  if (w.length > 5 && w.endsWith('ing')) return w.substring(0, w.length - 3);
  if (w.length > 4 && w.endsWith('es')) return w.substring(0, w.length - 2);
  if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss')) return w.substring(0, w.length - 1);
  return w;
}

/// BM25 keyword search. No embedding service needed, works the same on every
/// deploy; good enough for a few thousand short documents.
class Bm25Index {
  Bm25Index(this.docs) {
    for (final d in docs) {
      final t = terms('${d.title} ${d.title} ${d.text}');
      _tf.add(_count(t));
      _len.add(t.length);
      for (final w in t.toSet()) {
        _df[w] = (_df[w] ?? 0) + 1;
      }
    }
    _avg = _len.isEmpty ? 1 : _len.reduce((a, b) => a + b) / _len.length;
  }

  final List<Doc> docs;
  final _tf = <Map<String, int>>[];
  final _len = <int>[];
  final _df = <String, int>{};
  late final double _avg;

  static Map<String, int> _count(List<String> t) {
    final m = <String, int>{};
    for (final w in t) {
      m[w] = (m[w] ?? 0) + 1;
    }
    return m;
  }

  List<(Doc, double)> search(String query, {int limit = 6, double k1 = 1.4, double b = 0.75}) {
    final q = terms(query).toSet();
    if (q.isEmpty) return const [];
    final n = docs.length;
    final scored = <(Doc, double)>[];
    for (var i = 0; i < n; i++) {
      var s = 0.0;
      for (final w in q) {
        final f = _tf[i][w];
        if (f == null) continue;
        final idf = math.log(1 + (n - _df[w]! + 0.5) / (_df[w]! + 0.5));
        s += idf * f * (k1 + 1) / (f + k1 * (1 - b + b * _len[i] / _avg));
      }
      if (s > 0) scored.add((docs[i], s));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.take(limit).toList();
  }
}

String? _src(Map<String, String> titles, Object? source) {
  if (source is! Map) return null;
  return '${titles[source['file']] ?? source['file']}, p. ${source['page']}';
}

/// Turns the published content files into search documents.
List<Doc> contentDocs(Map<String, Object?> content) {
  final docs = <Doc>[];
  final crops = content['crops'] as Map?;
  final titles = ((crops?['sources'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', '$v'));
  for (final c in (crops?['crops'] as List?) ?? const []) {
    final crop = c as Map;
    final id = '${crop['id']}';
    final name = '${crop['name']}';
    for (final MapEntry(key: field, value: facts) in ((crop['agronomy'] as Map?) ?? const {}).entries) {
      final list = (facts as List?) ?? const [];
      if (list.isEmpty) continue;
      docs.add(Doc(
        id: 'crops:$id.$field',
        title: '$name ${'$field'.replaceAll('_', ' ')}',
        text: [for (final f in list) '${(f as Map)['text']} (${_src(titles, f['source']) ?? 'Easy Farm'})'].join('\n'),
        cropId: id,
        source: _src(titles, (list.first as Map)['source']),
      ));
    }
    for (final d in (crop['diseases'] as List?) ?? const []) {
      final p = d as Map;
      docs.add(Doc(
        id: 'crops:$id.problem.${p['id']}',
        title: '$name ${p['name']}',
        text: [
          for (final k in ['cause', 'symptoms', 'action_now', 'threshold', 'prevention'])
            if (p[k] != null) '$k: ${p[k]}',
          if (p['no_cure'] == true) 'There is no cure.',
        ].join('\n'),
        cropId: id,
        source: _src(titles, p['source']),
      ));
    }
    final guides = <String, Object?>{'general': crop['general_guide'], ...?(crop['regional_guides'] as Map?)?.cast<String, Object?>()};
    for (final MapEntry(key: key, value: g) in guides.entries) {
      for (final (i, s) in (((g as Map?)?['sections'] as List?) ?? const []).indexed) {
        if ((s as Map)['placeholder'] == true) continue;
        docs.add(Doc(id: 'crops:$id.guide.$key.$i', title: '$name ${s['title']} (region $key)', text: '${s['body']}', cropId: id));
      }
    }
  }
  for (final v in ((content['seed_varieties'] as Map?)?['varieties'] as List?) ?? const []) {
    final m = v as Map;
    docs.add(Doc(
      id: 'seeds:${m['id']}',
      title: '${m['crop']} variety ${m['name']}',
      text: [
        'Company: ${m['company'] ?? 'unknown'}',
        if (m['maturity_group'] != null) 'Maturity: ${m['maturity_group']}',
        if (m['regions_dryland'] != null) 'Dryland regions: ${m['regions_dryland']}',
        if (m['drought_tolerance'] != null) 'Drought tolerance: ${m['drought_tolerance']}',
        if (m['notes'] != null) '${m['notes']}',
        if (m['active'] == false) 'Not on the company\'s current list.',
      ].join('\n'),
      cropId: m['crop'] as String?,
    ));
  }
  for (final MapEntry(key: k, value: v) in (((content['weather_rules'] as Map?)?['messages'] as Map?) ?? const {}).entries) {
    docs.add(Doc(id: 'weather_rules:$k', title: 'weather advice $k', text: v is Map ? v.values.join(' ') : '$v'));
  }
  for (final r in ((content['growth_rules'] as Map?)?['rules'] as List?) ?? const []) {
    final m = r as Map;
    docs.add(Doc(
      id: 'growth_rules:${m['id']}',
      title: '${m['cause']}',
      text: 'Why: ${m['why']}\nDo now: ${m['do_now']}\nNext season: ${m['next_season']}',
    ));
  }
  for (final e in ((content['faq'] as Map?)?['entries'] as List?) ?? const []) {
    final m = e as Map;
    docs.add(Doc(
      id: 'faq:${m['id']}',
      title: '${m['question']} ${((m['tags'] as List?) ?? const []).join(' ')}',
      text: '${m['answer']}',
      cropId: m['crop'] as String?,
      source: _src(titles, m['source']),
    ));
  }
  return docs;
}

/// PDF chunks built by tool/build_pdf_index.dart: [{file, title, page, text}].
List<Doc> pdfDocs(List<Object?> chunks) => [
      for (final c in chunks)
        if (c is Map)
          Doc(
            id: 'pdf:${c['file']}#p${c['page']}',
            title: '${c['title']} page ${c['page']}',
            text: '${c['text']}',
            source: '${c['title']}, p. ${c['page']}',
          ),
    ];
