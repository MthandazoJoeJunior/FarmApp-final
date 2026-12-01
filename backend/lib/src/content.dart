import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'store.dart';

/// Content files the app can download. Same names as the app's assets/data.
const contentNames = {
  'crops',
  'regions',
  'districts',
  'seed_varieties',
  'growth_benchmarks',
  'growth_rules',
  'weather_rules',
  'experts',
  'faq',
  'links',
  'disease_label_map',
  'health_followups',
  'crop_protection',
  'symptoms',
};

/// Top-level keys each file must keep so the app can read it. The app also
/// parses a download before using it and keeps the bundled copy otherwise.
const _requiredKeys = {
  'crops': ['crops', 'sources', 'soil_and_lime'],
  'regions': ['regions', 'provinces'],
  'districts': ['districts'],
  'seed_varieties': ['varieties', 'companies', 'maturity_groups'],
  'growth_benchmarks': ['settings', 'crops'],
  'growth_rules': ['survey', 'rules'],
  'weather_rules': ['rules', 'crops', 'messages'],
  'experts': ['types', 'experts'],
  'faq': ['entries'],
  'links': ['seed_companies'],
  'disease_label_map': ['entries'],
  'health_followups': ['questions'],
  'crop_protection': ['safety_rules', 'entries'],
  'symptoms': ['groups', 'symptoms'],
};

class ContentError implements Exception {
  const ContentError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Checks a content file before it can be saved as a draft or published.
List<String> validateContent(String name, Object? json) {
  if (!contentNames.contains(name)) return ['Unknown content name "$name"'];
  if (json is! Map) return ['The file must be a JSON object'];
  final problems = <String>[
    for (final k in _requiredKeys[name] ?? const <String>[])
      if (!json.containsKey(k)) 'Missing "$k"',
  ];
  // A few deeper checks for the files agronomists edit most.
  if (name == 'faq') {
    for (final (i, e) in ((json['entries'] as List?) ?? const []).indexed) {
      if (e is! Map || e['id'] == null || e['question'] == null || e['answer'] == null) {
        problems.add('entries[$i] needs id, question and answer');
      }
    }
  }
  if (name == 'experts') {
    final types = {for (final t in (json['types'] as List?) ?? const []) (t as Map)['id']};
    for (final (i, e) in ((json['experts'] as List?) ?? const []).indexed) {
      if (e is! Map || e['id'] == null || e['name'] == null || !types.contains(e['type'])) {
        problems.add('experts[$i] needs id, name and a known type');
      }
    }
  }
  if (name == 'crop_protection') {
    for (final (i, e) in ((json['entries'] as List?) ?? const []).indexed) {
      if (e is Map && (e['dose'] != null || e['rate'] != null)) problems.add('entries[$i]: doses are not allowed');
    }
  }
  return problems;
}

/// Bytes the app downloads; their sha256 is in the manifest.
List<int> contentBytes(Object? json) => utf8.encode(jsonEncode(json));

/// Drafts and published versions of the content files.
class ContentService {
  ContentService(this.store, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Store store;
  final DateTime Function() _clock;

  static const _manifestKey = 'content/published/manifest';

  Future<Map<String, dynamic>> manifest() async =>
      ((await store.read(_manifestKey)) as Map?)?.cast<String, dynamic>() ?? {'revision': 0, 'files': <String, dynamic>{}};

  Future<Object?> published(String name) => store.read('content/published/$name');
  Future<Object?> draft(String name) => store.read('content/drafts/$name');

  Future<void> saveDraft(String name, Object? json) async {
    final problems = validateContent(name, json);
    if (problems.isNotEmpty) throw ContentError(problems.join('; '));
    await store.write('content/drafts/$name', json);
  }

  /// Publishes the draft (or [json]) as the next revision of [name].
  Future<Map<String, dynamic>> publish(String name, {Object? json, String? note}) async {
    final value = json ?? await draft(name);
    if (value == null) throw ContentError('No draft for "$name"');
    final problems = validateContent(name, value);
    if (problems.isNotEmpty) throw ContentError(problems.join('; '));
    final m = await manifest();
    final files = (m['files'] as Map).cast<String, dynamic>();
    final rev = (((files[name] as Map?)?['revision'] as int?) ?? 0) + 1;
    final bytes = contentBytes(value);
    // Keep the old revision so a bad publish can be rolled back by hand.
    final old = await published(name);
    if (old != null) await store.write('content/history/$name/${rev - 1}', old);
    await store.write('content/published/$name', value);
    files[name] = {
      'revision': rev,
      'sha256': sha256.convert(bytes).toString(),
      'size': bytes.length,
      'published_at': _clock().toUtc().toIso8601String(),
      'note': ?note,
    };
    final next = {'revision': ((m['revision'] as int?) ?? 0) + 1, 'files': files};
    await store.write(_manifestKey, next);
    await store.delete('content/drafts/$name');
    return next;
  }

  /// On first start: publish the app's bundled files as revision 1.
  Future<int> seedFrom(String dir) async {
    final m = await manifest();
    if ((m['files'] as Map).isNotEmpty) return 0;
    var n = 0;
    for (final name in contentNames) {
      final f = File('$dir/$name.json');
      if (!f.existsSync()) continue;
      await publish(name, json: jsonDecode(await f.readAsString()), note: 'bundled with the app');
      n++;
    }
    return n;
  }
}
