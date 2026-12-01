import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'admin_page.dart';
import 'chat/chat.dart';
import 'chat/retrieval.dart';
import 'config.dart';
import 'content.dart';
import 'csv.dart';
import 'device_auth.dart';
import 'disease/disease_provider.dart';
import 'limits.dart';
import 'llm/llm.dart';
import 'log.dart';
import 'sse.dart';
import 'store.dart';
import 'vision.dart';
import 'weather.dart';

/// Everything the server needs; tests pass fakes.
class Services {
  Services({
    required this.config,
    required this.store,
    required this.llm,
    required this.disease,
    required this.weather,
    Log? log,
    DateTime Function()? clock,
    List<Doc> pdfChunks = const [],
  })  : log = log ?? Log(),
        clock = clock ?? DateTime.now,
        _pdfChunks = pdfChunks {
    tokens = DeviceTokens(config.deviceTokenSecret, clock: this.clock);
    limits = RateLimiter(store, {
      Quota.scans: config.scansPerDay,
      Quota.chat: config.chatPerDay,
      Quota.weather: config.weatherPerDay,
    }, clock: this.clock);
    spend = SpendTracker(store, capUsd: config.monthlySpendCapUsd, webhook: config.alertWebhookUrl, log: this.log, clock: this.clock);
    content = ContentService(store, clock: this.clock);
  }

  final Config config;
  final Store store;
  final LlmProvider llm;
  final DiseaseProvider disease;
  final WeatherProxy weather;
  final Log log;
  final DateTime Function() clock;
  final List<Doc> _pdfChunks;
  late final DeviceTokens tokens;
  late final RateLimiter limits;
  late final SpendTracker spend;
  late final ContentService content;

  Bm25Index? _index;

  /// Search index over published content + PDF chunks; rebuilt after a publish.
  Future<Bm25Index> index() async {
    final cached = _index;
    if (cached != null) return cached;
    final files = <String, Object?>{
      for (final n in ['crops', 'seed_varieties', 'weather_rules', 'growth_rules', 'faq']) n: await content.published(n),
    };
    return _index = Bm25Index([...contentDocs(files), ..._pdfChunks]);
  }

  void contentChanged() => _index = null;
}

Response _json(Object? body, {int status = 200, Map<String, String> headers = const {}}) =>
    Response(status, body: jsonEncode(body), headers: {'content-type': 'application/json; charset=utf-8', ...headers});

Response _error(int status, String code, String message) => _json({
      'error': {'code': code, 'message': message},
    }, status: status);

Future<Map<String, dynamic>> _body(Request r, {int maxBytes = 8 * 1024 * 1024}) async {
  final len = r.contentLength;
  if (len != null && len > maxBytes) throw const BadRequest('Request too large');
  final text = await r.readAsString();
  if (text.length > maxBytes * 1.4) throw const BadRequest('Request too large');
  final v = jsonDecode(text);
  if (v is! Map<String, dynamic>) throw const BadRequest('JSON object expected');
  return v;
}

const _deviceKey = 'easy_farm.device';

String _device(Request r) => r.context[_deviceKey]! as String;

/// Builds the HTTP handler: routes + device check + logging + error handling.
Handler buildHandler(Services s) {
  final api = Router();
  final open = Router();
  final ipRegistrations = <String, int>{};

  // ------------------------------------------------------------ open routes
  open.get('/healthz', (Request r) => _json({'ok': true}));

  open.post('/v1/device/register', (Request r) async {
    final body = await _body(r, maxBytes: 4096);
    final ip = r.headers['x-forwarded-for']?.split(',').first.trim() ?? 'local';
    final day = s.clock().toUtc().toIso8601String().substring(0, 10);
    final key = '$day:$ip';
    ipRegistrations[key] = (ipRegistrations[key] ?? 0) + 1;
    if (ipRegistrations[key]! > 20) return _error(429, 'quota', 'Too many registrations from this network today.');
    try {
      final t = s.tokens.issue('${body['install_id'] ?? ''}');
      return _json({'token': t.token, 'expires': t.expires.toIso8601String()});
    } on FormatException catch (e) {
      return _error(400, 'bad_request', e.message);
    }
  });

  open.get('/v1/content/manifest', (Request r) async {
    final m = await s.content.manifest();
    final files = (m['files'] as Map).map((k, v) => MapEntry(k, {...(v as Map), 'url': '/v1/content/$k'}));
    return _json({'revision': m['revision'], 'files': files}, headers: {'cache-control': 'public, max-age=300'});
  });

  open.get('/v1/content/<name>', (Request r, String name) async {
    if (!contentNames.contains(name)) return _error(404, 'not_found', 'No such content file');
    final v = await s.content.published(name);
    if (v == null) return _error(404, 'not_found', 'Not published yet');
    final bytes = contentBytes(v);
    return Response.ok(bytes, headers: {
      'content-type': 'application/json; charset=utf-8',
      'etag': '"${sha256.convert(bytes)}"',
      'cache-control': 'public, max-age=3600',
    });
  });

  open.get('/admin', (Request r) => Response.ok(adminPageHtml, headers: {
        'content-type': 'text/html; charset=utf-8',
        'content-security-policy': "default-src 'self'; script-src 'unsafe-inline'; style-src 'unsafe-inline'",
      }));

  // -------------------------------------------------------- device routes
  Future<Response?> quota(Request r, Quota q) async =>
      await s.limits.take(_device(r), q) ? null : _error(429, 'quota', 'Daily limit reached. Try again tomorrow.');

  Future<Response?> paidAllowed() async => await s.spend.allowed()
      ? null
      : _error(503, 'spend_cap', 'The checking service is paused for the rest of the month. Use the guides and the symptom checker.');

  Future<void> keepIfConsented(Request r, Map<String, dynamic> body, List<String> images, String kind, Map<String, Object?> result) async {
    if (body['keep_photos'] != true) return; // default: photos are never written anywhere
    final id = '${s.clock().millisecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
    final base = 'consented/${_device(r)}/$kind-$id';
    for (final (i, img) in images.indexed) {
      await s.store.writeBytes('$base/$i.jpg', base64Decode(img));
    }
    await s.store.write('$base/meta', {'crop': body['crop'], 'region': body['region'], 'result': result, 'at': s.clock().toUtc().toIso8601String()});
  }

  api.post('/v1/vision/growth', (Request r) async {
    if (await quota(r, Quota.scans) case final e?) return e;
    if (await paidAllowed() case final e?) return e;
    final body = await _body(r);
    final out = await visionGrowth(s.llm, body);
    await s.spend.add(out.usage.costUsd(s.config.llmInputUsdPerMTok, s.config.llmOutputUsdPerMTok), 'vision_growth');
    await keepIfConsented(r, body, out.images, 'growth', out.body);
    return _json(out.body);
  });

  api.post('/v1/vision/health', (Request r) async {
    if (await quota(r, Quota.scans) case final e?) return e;
    if (await paidAllowed() case final e?) return e;
    final body = await _body(r);
    final out = await visionHealth(s.llm, s.disease, body);
    await s.spend.add(out.providerUsd, 'disease_provider');
    await s.spend.add(out.usage.costUsd(s.config.llmInputUsdPerMTok, s.config.llmOutputUsdPerMTok), 'vision_health');
    await keepIfConsented(r, body, out.images, 'health', out.body);
    s.log.info('health_result', {
      'crop': body['crop'],
      'top': (out.body['issues'] as List).isEmpty ? null : ((out.body['issues'] as List).first as Map)['label'],
      'rejected': (out.body['rejected_labels'] as List).length,
    });
    return _json(out.body);
  });

  api.post('/v1/chat', (Request r) async {
    if (await quota(r, Quota.chat) case final e?) return e;
    if (await paidAllowed() case final e?) return e;
    final body = await _body(r, maxBytes: 256 * 1024);
    final built = buildChat(body, await s.index());
    final filter = DoseFilter(built.used.map((d) => d.text).join('\n'));
    final controller = StreamController<List<int>>();

    unawaited(() async {
      var usage = const LlmUsage();
      try {
        await for (final e in s.llm.stream(system: built.system, messages: built.messages)) {
          switch (e) {
            case LlmDelta(:final text):
              final safe = filter.add(text);
              if (safe.isNotEmpty) controller.add(sseBytes('token', {'text': safe}));
            case LlmDone(usage: final u):
              usage = u;
          }
        }
        final rest = filter.flush();
        if (rest.isNotEmpty) controller.add(sseBytes('token', {'text': rest}));
      } on LlmRefused {
        controller.add(sseBytes('token', {
          'text': 'I can\'t help with that here. Please ask your AGRITEX officer, or ask me another farming question.',
        }));
      } catch (e) {
        s.log.error('chat_stream_failed', {'error': '$e'});
        controller.add(sseBytes('error', {'message': 'The assistant could not answer. Please try again.'}));
      }
      controller.add(sseBytes('final', {
        'actions': [for (final a in actionsFor(built.question, built.used, doseFiltered: filter.triggered)) a.toJson()],
        'sources': [for (final d in built.used) d.id],
      }));
      await controller.close();
      await s.spend.add(usage.costUsd(s.config.llmInputUsdPerMTok, s.config.llmOutputUsdPerMTok), 'chat');
    }());

    return Response.ok(controller.stream, headers: {
      'content-type': 'text/event-stream; charset=utf-8',
      'cache-control': 'no-cache',
      'x-accel-buffering': 'no',
    }, context: {'shelf.io.buffer_output': false});
  });

  api.get('/v1/weather', (Request r) async {
    if (await quota(r, Quota.weather) case final e?) return e;
    final lat = double.tryParse(r.url.queryParameters['lat'] ?? '');
    final lon = double.tryParse(r.url.queryParameters['lon'] ?? '');
    if (lat == null || lon == null) return _error(400, 'bad_request', 'lat and lon are required');
    final kind = r.url.queryParameters['kind'] == 'seasonal' ? 'seasonal' : 'forecast';
    final text = await s.weather.get(lat, lon, kind: kind);
    return Response.ok(text, headers: {'content-type': 'application/json; charset=utf-8', 'x-data-source': 'Open-Meteo (CC BY 4.0)'});
  });

  Future<void> feedback(Request r, String kind, Map<String, dynamic> body) async {
    final f = (body['feedback'] as Map?)?.cast<String, Object?>();
    final keep = f?['keep_photos'] == true;
    final record = {
      'kind': kind,
      'at': s.clock().toUtc().toIso8601String(),
      for (final e in body.entries)
        if (e.key != 'images') e.key: e.value,
    };
    final id = '${s.clock().millisecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
    await s.store.write('feedback/${_device(r)}/$kind-$id', redact(record));
    if (keep && body['images'] is List) {
      for (final (i, img) in (body['images'] as List).indexed) {
        await s.store.writeBytes('consented/${_device(r)}/feedback-$id/$i.jpg', base64Decode('$img'));
      }
    }
  }

  api.post('/v1/health/feedback', (Request r) async {
    await feedback(r, 'health', await _body(r));
    return _json({'ok': true});
  });

  api.post('/v1/chat/feedback', (Request r) async {
    final body = await _body(r, maxBytes: 64 * 1024);
    await feedback(r, 'chat', {'message_id': body['message_id'], 'rating': body['rating']});
    return _json({'ok': true});
  });

  api.post('/v1/health/unmapped-labels', (Request r) async {
    final body = await _body(r, maxBytes: 64 * 1024);
    await s.store.appendLine('review/unmapped_labels', {
      'at': s.clock().toUtc().toIso8601String(),
      'crop': body['crop'],
      'labels': [for (final l in (body['labels'] as List?) ?? const []) '$l'].take(10).toList(),
    });
    return _json({'ok': true});
  });

  /// "Delete my data": everything stored for this device.
  api.delete('/v1/device/data', (Request r) async {
    final device = _device(r);
    var n = 0;
    for (final prefix in ['consented/$device/', 'feedback/$device/']) {
      for (final k in await s.store.keys(prefix)) {
        await s.store.delete(k);
        n++;
      }
    }
    for (final k in await s.store.keys('limits/')) {
      if (k.contains('/$device/')) await s.store.delete(k);
    }
    s.log.info('device_data_deleted', {'device': deviceRef(device), 'items': n});
    return _json({'deleted': n});
  });

  // ---------------------------------------------------------------- admin
  final admin = Router();
  admin.get('/admin/api/content', (Request r) async {
    final drafts = [for (final k in await s.store.keys('content/drafts/')) k.substring('content/drafts/'.length)];
    return _json({'manifest': await s.content.manifest(), 'drafts': drafts, 'names': contentNames.toList()..sort()});
  });
  admin.get('/admin/api/content/<name>', (Request r, String name) async {
    final v = r.url.queryParameters['draft'] == '1' ? await s.content.draft(name) : await s.content.published(name);
    return v == null ? _error(404, 'not_found', 'Nothing there') : _json(v);
  });
  admin.put('/admin/api/content/<name>', (Request r, String name) async {
    try {
      await s.content.saveDraft(name, jsonDecode(await r.readAsString()));
      return _json({'ok': true});
    } on ContentError catch (e) {
      return _error(400, 'invalid', e.message);
    } on FormatException catch (e) {
      return _error(400, 'invalid', 'Not valid JSON: ${e.message}');
    }
  });
  admin.post('/admin/api/content/<name>/publish', (Request r, String name) async {
    try {
      final m = await s.content.publish(name, note: r.url.queryParameters['note']);
      s.contentChanged();
      s.log.info('content_published', {'file': name, 'revision': (m['files'] as Map)[name]['revision']});
      return _json(m);
    } on ContentError catch (e) {
      return _error(400, 'invalid', e.message);
    }
  });
  admin.post('/admin/api/import/<name>', (Request r, String name) async {
    final csv = await r.readAsString();
    final previous = ((await s.content.published(name)) as Map?)?.cast<String, Object?>() ?? {};
    final Map<String, Object?> json = switch (name) {
      'faq' => faqFromCsv(csv, previous: previous),
      'experts' => expertsFromCsv(csv, previous: previous),
      _ => throw const BadRequest('CSV import is for faq and experts'),
    };
    try {
      await s.content.saveDraft(name, json);
      return _json({'ok': true, 'rows': ((json['entries'] ?? json['experts']) as List).length});
    } on ContentError catch (e) {
      return _error(400, 'invalid', e.message);
    }
  });
  admin.get('/admin/api/spend', (Request r) async => _json({'month_usd': await s.spend.spent(), 'cap_usd': s.config.monthlySpendCapUsd}));
  admin.get('/admin/api/review/unmapped', (Request r) async => _json(await s.store.read('review/unmapped_labels') ?? const []));

  // ----------------------------------------------------------- middleware
  Middleware deviceCheck() => (inner) => (r) async {
        final device = s.tokens.verify(r.headers['x-device-token']);
        if (device == null) return _error(401, 'device', 'Register this device first.');
        return inner(r.change(context: {_deviceKey: device}));
      };

  Middleware adminCheck() => (inner) => (r) async {
        final token = s.config.adminToken;
        final given = r.headers['authorization']?.replaceFirst('Bearer ', '');
        if (token == null) return _error(404, 'not_found', 'Admin is not enabled');
        if (given == null || sha256.convert(utf8.encode(given)) != sha256.convert(utf8.encode(token))) {
          return _error(401, 'admin', 'Wrong admin token');
        }
        return inner(r);
      };

  final apiHandler = const Pipeline().addMiddleware(deviceCheck()).addHandler(api.call);
  final adminHandler = const Pipeline().addMiddleware(adminCheck()).addHandler(admin.call);

  Future<Response> route(Request r) async {
    final path = '/${r.url.path}';
    if (path.startsWith('/admin/api/')) return adminHandler(r);
    final res = await open.call(r);
    if (res.statusCode != 404 || path == '/admin' || path.startsWith('/v1/content/')) return res;
    return apiHandler(r);
  }

  return (Request r) async {
    final sw = Stopwatch()..start();
    Response res;
    try {
      res = await route(r);
    } on BadRequest catch (e) {
      res = _error(400, 'bad_request', e.message);
    } on FormatException catch (e) {
      res = _error(400, 'bad_request', e.message);
    } on LlmRefused {
      res = _error(422, 'refused', 'The checking service could not look at this photo. Please ask an expert.');
    } on ProviderUnavailable catch (e) {
      s.log.error('provider_unavailable', {'error': e.message});
      res = _error(503, 'not_configured', 'The checking service is not available right now.');
    } on LlmError catch (e) {
      s.log.error('llm_error', {'status': e.status, 'error': e.message});
      res = _error(502, 'upstream', 'The checking service is busy. Please try again.');
    } catch (e) {
      s.log.error('unhandled', {'error': '$e'});
      res = _error(500, 'server', 'Something went wrong.');
    }
    s.log.info('request', {
      'method': r.method,
      'path': '/${r.url.path}',
      'status': res.statusCode,
      'ms': sw.elapsedMilliseconds,
      'device': deviceRef(s.tokens.verify(r.headers['x-device-token'])),
      // Query values (e.g. weather lat/lon) are rounded by redact().
      'query': r.url.queryParameters.map((k, v) => MapEntry(k, double.tryParse(v) ?? v)),
    });
    return res;
  };
}
