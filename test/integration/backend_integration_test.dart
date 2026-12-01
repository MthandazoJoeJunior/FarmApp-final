// The app against the backend's real response formats (../contract/, written
// by backend/test/contract_test.dart) through a fake HTTP adapter, plus the
// release plumbing: device tokens, outbox back-off and content updates.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:easy_farm/core/config/app_config.dart';
import 'package:easy_farm/core/network/api_client.dart';
import 'package:easy_farm/core/network/device_auth.dart';
import 'package:easy_farm/core/network/outbox.dart';
import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/data/content_cache.dart';
import 'package:easy_farm/data/models/crop.dart';
import 'package:easy_farm/features/chat/data/chat_service.dart';
import 'package:easy_farm/features/chat/domain/chat_models.dart';
import 'package:easy_farm/features/content/content_updates.dart';
import 'package:easy_farm/features/growth/data/growth_vision_service.dart';
import 'package:easy_farm/features/growth/domain/growth_models.dart';
import 'package:easy_farm/features/health/data/health_service.dart';
import 'package:easy_farm/features/health/domain/health_interpretation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

String contract(String name) => File('contract/$name').readAsStringSync();

/// Answers requests like the backend would; records what the app sent.
class FakeBackend implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final routes = <String, ResponseBody Function(RequestOptions o)>{};
  int registrations = 0;

  static ResponseBody json(Object body, [int status = 200]) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {
        Headers.contentTypeHeader: ['application/json'],
      });

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(o);
    if (o.path == '/v1/device/register') {
      registrations++;
      return json({'token': 'token-$registrations', 'expires': '2027-06-01T00:00:00Z'});
    }
    final handler = routes['${o.method} ${o.path}'];
    if (handler == null) return json({'error': {'code': 'not_found', 'message': 'no route'}}, 404);
    return handler(o);
  }

  @override
  void close({bool force = false}) {}
}

const live = AppConfig(apiBaseUrl: 'https://api.easyfarm.test', useMocks: false);

({ApiClient api, FakeBackend backend, MemoryJsonStore store}) client() {
  final backend = FakeBackend();
  final store = MemoryJsonStore();
  final dio = Dio()..httpClientAdapter = backend;
  final api = ApiClient(live, dio: dio, deviceAuth: DeviceAuth(store));
  // The registration client is separate: give it the same fake adapter.
  for (final i in dio.interceptors.whereType<DeviceTokenInterceptor>()) {
    i.plainForTests.httpClientAdapter = backend;
  }
  return (api: api, backend: backend, store: store);
}

final crops = CropCatalog.fromJson(jsonDecode(File('assets/data/crops.json').readAsStringSync()) as Map<String, dynamic>);

void main() {
  group('contract: the app reads the backend\'s responses', () {
    test('vision/health -> diagnosis, mapped to the disease library, follow-ups kept', () async {
      final c = client();
      c.backend.routes['POST /v1/vision/health'] = (_) => ResponseBody.fromString(contract('vision_health_response.json'), 200,
          headers: {Headers.contentTypeHeader: ['application/json']});
      final d = await ApiHealthService(c.api).diagnose(HealthRequest(images: [Uint8List(4)], cropId: 'maize'));
      expect(d.demo, isFalse);
      expect(d.candidates, ['Common rust', 'Southern rust']);
      final labels = DiseaseLabelMap.fromJson(jsonDecode(File('assets/data/disease_label_map.json').readAsStringSync()) as Map<String, dynamic>);
      final followUps = FollowUpLibrary.fromJson(jsonDecode(File('assets/data/health_followups.json').readAsStringSync()) as Map<String, dynamic>);
      final a = assessHealth(diagnosis: d, crop: crops.byId('maize')!, labels: labels, followUps: followUps);
      expect(a.top!.disease!.id, 'common_rust');
      // 20 s timeout for vision, device token attached.
      final sent = c.backend.requests.last;
      expect(sent.receiveTimeout, const Duration(seconds: 20));
      expect(sent.headers['X-Device-Token'], 'token-1');
    });

    test('vision/growth -> handles for the measuring screen', () async {
      final c = client();
      c.backend.routes['POST /v1/vision/growth'] = (_) => ResponseBody.fromString(contract('vision_growth_response.json'), 200,
          headers: {Headers.contentTypeHeader: ['application/json']});
      final r = await ApiGrowthVisionService(c.api)
          .analyse(jpeg: Uint8List(4), width: 600, height: 800, cropId: 'maize', reference: ReferenceKind.ruler30);
      expect(r.handles, isNotNull);
      expect(r.handles!.refTop, const PixelPoint(180, 440));
      expect(r.leafCountEstimate, 4);
    });

    test('chat stream -> tokens, then actions and sources', () async {
      final c = client();
      c.backend.routes['POST /v1/chat'] = (_) => ResponseBody(
          Stream.value(Uint8List.fromList(utf8.encode(contract('chat_stream.txt')))), 200,
          headers: {Headers.contentTypeHeader: ['text/event-stream']});
      final events = await ApiChatService(c.api).send(const ChatRequest(messages: [{'role': 'user', 'content': 'q'}], context: {})).toList();
      expect(events.whereType<TokenEvent>().map((e) => e.text).join(), contains('Put gypsum on at flowering.'));
      final last = events.last as FinalEvent;
      expect(last.actions.single.route, '/crops/groundnuts');
      expect(last.sources, ['faq:groundnut_gypsum']);
      expect(last.demo, isFalse);
    });

    test('error body -> ApiError with the server\'s plain words', () {
      final e = DioException(
        requestOptions: RequestOptions(path: '/v1/chat'),
        response: Response(requestOptions: RequestOptions(), statusCode: 401, data: jsonDecode(contract('error_response.json'))),
      );
      final err = ApiError.from(e)!;
      expect(err.code, 'device');
      expect(err.message, isNotEmpty);
    });

    test('chat quota error -> the farmer sees the server message', () async {
      final c = client();
      c.backend.routes['POST /v1/chat'] = (_) => ResponseBody.fromString(
          jsonEncode({'error': {'code': 'quota', 'message': 'Daily limit reached. Try again tomorrow.'}}), 429);
      Object? error;
      try {
        await ApiChatService(c.api).send(const ChatRequest(messages: [], context: {})).toList();
      } catch (e) {
        error = e;
      }
      expect(((error! as ChatFailed).cause! as ApiError).message, 'Daily limit reached. Try again tomorrow.');
    });
  });

  group('device token', () {
    test('registers once, reuses the token, and re-registers once on 401', () async {
      final c = client();
      var calls = 0;
      c.backend.routes['POST /v1/health/feedback'] = (o) {
        calls++;
        return o.headers['X-Device-Token'] == 'token-1'
            ? FakeBackend.json({'error': {'code': 'device', 'message': 'Register this device first.'}}, 401)
            : FakeBackend.json({'ok': true});
      };
      await c.api.post<Object?>('/v1/health/feedback', data: {});
      expect(c.backend.registrations, 2, reason: 'first token, then a new one after the 401');
      expect(calls, 2);
      await c.api.post<Object?>('/v1/health/feedback', data: {});
      expect(c.backend.registrations, 2);
      expect(await DeviceAuth(c.store).token(), 'token-2');
    });

    test('content endpoints need no token', () async {
      final c = client();
      c.backend.routes['GET /v1/content/manifest'] = (_) => FakeBackend.json({'revision': 0, 'files': {}});
      await c.api.get<Object?>('/v1/content/manifest');
      expect(c.backend.registrations, 0);
    });
  });

  group('outbox (feedback, ratings, deletions)', () {
    test('back-off doubles from 30 s and stops at 6 h', () {
      final r = Random(1);
      final d1 = retryDelay(1, random: r).inSeconds;
      final d3 = retryDelay(3, random: r).inSeconds;
      expect(d1, inInclusiveRange(24, 36));
      expect(d3, inInclusiveRange(96, 144));
      expect(retryDelay(30, random: r).inHours, lessThanOrEqualTo(7));
    });

    test('delivered items leave; network failures wait and retry; bad requests are dropped', () async {
      final c = client();
      var now = DateTime(2026, 12, 1, 10);
      final outbox = Outbox(c.store, c.api, clock: () => now, random: Random(2));
      var up = false;
      c.backend.routes['POST /v1/chat/feedback'] = (_) =>
          up ? FakeBackend.json({'ok': true}) : FakeBackend.json({'error': {'code': 'upstream', 'message': 'busy'}}, 503);
      c.backend.routes['POST /v1/health/unmapped-labels'] = (_) => FakeBackend.json({'error': {'code': 'bad_request', 'message': 'x'}}, 400);
      await outbox.add('POST', '/v1/chat/feedback', body: {'message_id': 'm1', 'rating': 1});
      await outbox.add('POST', '/v1/health/unmapped-labels', body: {'crop': 'maize', 'labels': ['x']});

      expect(await outbox.drain(), 0);
      final waiting = await outbox.items();
      expect(waiting.single.path, '/v1/chat/feedback', reason: 'the 400 is not retried');
      expect(waiting.single.attempts, 1);

      up = true;
      expect(await outbox.drain(), 0, reason: 'not due yet');
      now = now.add(const Duration(minutes: 1));
      expect(await outbox.drain(), 1);
      expect(await outbox.items(), isEmpty);
    });

    test('a queued deletion keeps the old device token', () async {
      final c = client();
      String? token;
      c.backend.routes['DELETE /v1/device/data'] = (o) {
        token = o.headers['X-Device-Token'] as String?;
        return FakeBackend.json({'deleted': 3});
      };
      final outbox = Outbox(c.store, c.api);
      await outbox.add('DELETE', '/v1/device/data', headers: {'X-Device-Token': 'old-token'});
      expect(await outbox.drain(), 1);
      expect(token, 'old-token');
      expect(c.backend.registrations, 0, reason: 'no new device was registered for it');
    });
  });

  group('content updates', () {
    test('newer files are downloaded, checked (sha256 + the app\'s parser) and used; bad ones are ignored', () async {
      final c = client();
      final faq = File('assets/data/faq.json').readAsStringSync();
      final faqJson = jsonDecode(faq) as Map<String, dynamic>;
      (faqJson['entries'] as List).add({'id': 'new_q', 'question': 'New?', 'answer': 'Yes.'});
      final newFaq = utf8.encode(jsonEncode(faqJson));
      final brokenCrops = utf8.encode(jsonEncode({'crops': 'not a list'}));
      final manifest = jsonDecode(contract('content_manifest.json')) as Map<String, dynamic>;
      manifest['files'] = {
        'faq': {...(manifest['files'] as Map)['faq'] as Map, 'revision': 2, 'sha256': sha256.convert(newFaq).toString()},
        'crops': {'revision': 5, 'sha256': sha256.convert(brokenCrops).toString(), 'url': '/v1/content/crops'},
        'links': {'revision': 1, 'sha256': 'wrong', 'url': '/v1/content/links'},
      };
      c.backend.routes['GET /v1/content/manifest'] = (_) => FakeBackend.json(manifest);
      c.backend.routes['GET /v1/content/faq'] = (_) => ResponseBody.fromBytes(newFaq, 200);
      c.backend.routes['GET /v1/content/crops'] = (_) => ResponseBody.fromBytes(brokenCrops, 200);
      c.backend.routes['GET /v1/content/links'] = (_) => ResponseBody.fromString(File('assets/data/links.json').readAsStringSync(), 200);

      final cache = ContentCache(c.store);
      expect(await checkForContentUpdates(c.api, cache), ['faq']);
      expect((await cache.index())['faq']['revision'], 2);

      final bundle = ContentAssetBundle(_Disk(), cache);
      expect(await bundle.loadString('assets/data/faq.json'), contains('new_q'));
      expect(await bundle.loadString('assets/data/crops.json'), File('assets/data/crops.json').readAsStringSync(),
          reason: 'the broken download was not used');

      // Same revision again: nothing to download.
      c.backend.requests.clear();
      manifest['files'] = {'faq': (manifest['files'] as Map)['faq']};
      expect(await checkForContentUpdates(c.api, cache), isEmpty);
      expect(c.backend.requests.where((r) => r.path == '/v1/content/faq'), isEmpty);
    });

    test('with mocks on (no backend) nothing is fetched', () async {
      final api = ApiClient(const AppConfig(apiBaseUrl: '', useMocks: true));
      expect(await checkForContentUpdates(api, ContentCache(MemoryJsonStore())), isEmpty);
    });
  });
}

class _Disk extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(File(key).readAsBytesSync());

  @override
  Future<String> loadString(String key, {bool cache = true}) async => File(key).readAsStringSync();
}
