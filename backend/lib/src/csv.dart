/// Minimal RFC 4180 CSV reader for the admin spreadsheet import.
library;

List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var i = 0;
  final s = text.replaceAll('\r\n', '\n');
  while (i < s.length) {
    final c = s[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n') {
      row.add(field.toString());
      field.clear();
      if (row.any((f) => f.trim().isNotEmpty)) rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
    i++;
  }
  row.add(field.toString());
  if (row.any((f) => f.trim().isNotEmpty)) rows.add(row);
  return rows;
}

/// Rows as maps keyed by the header row (lower-case, trimmed).
List<Map<String, String>> csvRecords(String text) {
  final rows = parseCsv(text);
  if (rows.isEmpty) return const [];
  final header = [for (final h in rows.first) h.trim().toLowerCase()];
  return [
    for (final r in rows.skip(1))
      {for (var i = 0; i < header.length; i++) header[i]: i < r.length ? r[i].trim() : ''},
  ];
}

String? _v(Map<String, String> r, String k) => (r[k] ?? '').isEmpty ? null : r[k];

/// FAQ sheet columns: id, question, answer, tags (separated by ;), crop, route, source_file, source_page.
Map<String, Object?> faqFromCsv(String text, {Map<String, Object?>? previous}) => {
      '_comment': previous?['_comment'] ?? 'FAQ for Help & Support and the chat.',
      'version': DateTime.now().toUtc().toIso8601String().substring(0, 10),
      'entries': [
        for (final r in csvRecords(text))
          {
            'id': r['id'],
            'origin': _v(r, 'origin') ?? (_v(r, 'source_file') == null ? 'app' : 'docs'),
            'question': r['question'],
            'answer': (r['answer'] ?? '').replaceAll(r'\n', '\n'),
            'tags': [for (final t in (r['tags'] ?? '').split(';')) if (t.trim().isNotEmpty) t.trim()],
            'crop': ?_v(r, 'crop'),
            'route': ?_v(r, 'route'),
            'source': _v(r, 'source_file') == null
                ? null
                : {'file': r['source_file'], 'page': int.tryParse(r['source_page'] ?? '') ?? 0},
          },
      ],
    };

/// Experts sheet columns: id, type, name, office, province, district, phone, whatsapp, email, hours, source.
Map<String, Object?> expertsFromCsv(String text, {required Map<String, Object?> previous}) => {
      '_comment': previous['_comment'],
      'version': DateTime.now().toUtc().toIso8601String().substring(0, 10),
      'types': previous['types'],
      'experts': [
        for (final r in csvRecords(text))
          {
            for (final k in ['id', 'type', 'name', 'office', 'province', 'district', 'phone', 'whatsapp', 'email', 'hours', 'source'])
              k: _v(r, k),
          },
      ],
    };
