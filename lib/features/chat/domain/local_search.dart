/// Offline search over the FAQ, crop guides and the disease library. Pure Dart.
library;

import '../../../data/models/crop.dart';
import '../../support/faq.dart';
import 'chat_models.dart';

const _stop = {
  'a', 'an', 'and', 'are', 'at', 'be', 'can', 'do', 'does', 'for', 'from', 'how', 'i', 'in', 'is', 'it', 'my',
  'of', 'on', 'or', 'should', 'the', 'to', 'what', 'when', 'where', 'which', 'who', 'why', 'will', 'with', 'you',
  'your', 'much', 'many', 'me', 'get', 'put', 'go', 'goes', 'if', 'this', 'that', 'there', 'about', 'any',
};

/// Lower-case words, stop words removed, simple plural/ing endings trimmed.
List<String> searchTerms(String text) => [
      for (final w in text.toLowerCase().split(RegExp(r'[^a-z0-9:]+')))
        if (w.length > 1 && !_stop.contains(w)) _stem(w),
    ];

String _stem(String w) {
  if (w.length > 5 && w.endsWith('ing')) return w.substring(0, w.length - 3);
  if (w.length > 4 && w.endsWith('es')) return w.substring(0, w.length - 2);
  if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss')) return w.substring(0, w.length - 1);
  return w;
}

class _Doc {
  _Doc(this.result, String title, String body)
      : titleTerms = searchTerms(title).toSet(),
        bodyTerms = searchTerms(body).toSet();

  final LocalResult result;
  final Set<String> titleTerms;
  final Set<String> bodyTerms;
}

class LocalSearch {
  LocalSearch._(this._docs);

  /// FAQ entries, the guide for the farmer's region and every crop's problems.
  factory LocalSearch.build({required FaqCatalog faq, required CropCatalog crops, String? guideKey}) {
    String? src(SourceRef? s) => s == null ? null : '${crops.sources[s.file] ?? s.file}, page ${s.page}';
    final docs = <_Doc>[
      for (final e in faq.entries)
        _Doc(
          LocalResult(kind: 'faq', title: e.question, text: e.answer, route: e.route, source: src(e.source)),
          '${e.question} ${e.tags.join(' ')}',
          e.answer,
        ),
      for (final c in crops.crops) ...[
        for (final s in c.guideFor(guideKey).visibleSections)
          _Doc(
            LocalResult(kind: 'guide', title: '${c.name}: ${s.title}', text: s.body, route: '/crops/${c.id}'),
            '${c.name} ${s.title}',
            s.body,
          ),
        for (final d in c.problems)
          _Doc(
            LocalResult(
              kind: 'problem',
              title: '${c.name}: ${d.name}',
              text: [?d.symptoms, ?d.actionNow ?? d.treatment].join('\n\n'),
              route: '/crops/${c.id}',
              source: src(d.source),
            ),
            '${c.name} ${d.name}',
            [?d.symptoms, ?d.cause, ?d.treatment, ?d.prevention].join(' '),
          ),
      ],
    ];
    return LocalSearch._(docs);
  }

  final List<_Doc> _docs;

  /// Best matches first: title words count 3, body words 1. FAQ wins ties.
  List<LocalResult> search(String query, {int limit = 5}) {
    final terms = searchTerms(query).toSet();
    if (terms.isEmpty) return const [];
    final scored = <(double, int, _Doc)>[];
    for (final (i, d) in _docs.indexed) {
      var score = 0.0;
      for (final t in terms) {
        if (d.titleTerms.contains(t)) {
          score += 3;
        } else if (d.bodyTerms.contains(t)) {
          score += 1;
        }
      }
      if (score >= 2) scored.add((score + (d.result.kind == 'faq' ? 0.5 : 0), i, d));
    }
    scored.sort((a, b) {
      final s = b.$1.compareTo(a.$1);
      return s != 0 ? s : a.$2.compareTo(b.$2);
    });
    return [for (final s in scored.take(limit)) s.$3.result];
  }
}
