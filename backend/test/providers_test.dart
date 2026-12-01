import 'dart:convert';

import 'package:easy_farm_backend/easy_farm_backend.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('AnthropicProvider', () {
    test('JSON call: headers, image block, schema, effort and fallbacks', () async {
      late http.Request sent;
      final client = MockClient((r) async {
        sent = r;
        return http.Response(
            jsonEncode({
              'stop_reason': 'end_turn',
              'content': [
                {'type': 'thinking', 'thinking': ''},
                {'type': 'text', 'text': '{"ok": true}'},
              ],
              'usage': {'input_tokens': 1200, 'output_tokens': 80, 'cache_read_input_tokens': 0},
            }),
            200);
      });
      final p = AnthropicProvider(apiKey: 'sk-test', client: client);
      final r = await p.json(
        system: 'sys',
        content: const [LlmImage('AAAA'), LlmText('hello')],
        schema: {'type': 'object', 'additionalProperties': false, 'properties': {}},
      );
      expect(r.json, {'ok': true});
      expect(r.usage.inputTokens, 1200);
      expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(sent.headers['x-api-key'], 'sk-test');
      expect(sent.headers['anthropic-version'], '2026-10-21');
      expect(sent.headers['anthropic-beta'], 'server-side-fallback-2026-07-01');
      final body = jsonDecode(sent.body) as Map;
      expect(body['model'], 'claude-opus-5-5');
      expect(body['fallbacks'], 'default');
      expect(body.containsKey('thinking'), isFalse, reason: 'adaptive thinking is the default on Claude Opus 5.5');
      expect(body['output_config'], {
        'effort': 'medium',
        'format': {
          'type': 'json_schema',
          'schema': {'type': 'object', 'additionalProperties': false, 'properties': {}},
        },
      });
      final content = ((body['messages'] as List).single as Map)['content'] as List;
      expect(content.first, {
        'type': 'image',
        'source': {'type': 'base64', 'media_type': 'image/jpeg', 'data': 'AAAA'},
      });
    });

    test('refusal stop reason -> LlmRefused (content is not read)', () async {
      final client = MockClient((r) async => http.Response(
          jsonEncode({'stop_reason': 'refusal', 'stop_details': {'category': 'bio'}, 'content': [], 'usage': {}}), 200));
      final p = AnthropicProvider(apiKey: 'k', client: client);
      expect(() => p.json(system: 's', content: const [LlmText('x')], schema: const {}), throwsA(isA<LlmRefused>()));
    });

    test('API errors carry the status', () async {
      final client = MockClient((r) async => http.Response(jsonEncode({'error': {'message': 'overloaded'}}), 529));
      final p = AnthropicProvider(apiKey: 'k', client: client);
      expect(
        () => p.json(system: 's', content: const [LlmText('x')], schema: const {}),
        throwsA(isA<LlmError>().having((e) => e.status, 'status', 529)),
      );
    });

    test('stream: text deltas only (thinking skipped), usage at the end', () async {
      const sse = 'event: message_start\ndata: {"type":"message_start","message":{"usage":{"input_tokens":900}}}\n\n'
          'event: content_block_delta\ndata: {"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"hmm"}}\n\n'
          'event: content_block_delta\ndata: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"Plant "}}\n\n'
          'event: content_block_delta\ndata: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"now."}}\n\n'
          'event: message_delta\ndata: {"type":"message_delta","delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":12}}\n\n'
          'event: message_stop\ndata: {"type":"message_stop"}\n\n';
      late http.BaseRequest sent;
      final client = MockClient.streaming((r, body) async {
        sent = r;
        return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
      });
      final p = AnthropicProvider(apiKey: 'k', client: client);
      final events = await p.stream(system: 's', messages: const [LlmMessage('user', 'hi')]).toList();
      expect(events.whereType<LlmDelta>().map((e) => e.text).join(), 'Plant now.');
      final done = events.last as LlmDone;
      expect(done.usage.inputTokens, 900);
      expect(done.usage.outputTokens, 12);
      expect(sent.url.path, '/v1/messages');
    });
  });

  group('KindwiseProvider', () {
    test('sends base64 images with Api-Key and reads crop.health suggestions', () async {
      late http.Request sent;
      final client = MockClient((r) async {
        sent = r;
        return http.Response(
            jsonEncode({
              'access_token': 'x',
              'result': {
                'is_plant': {'binary': true, 'probability': 0.98, 'threshold': 0.5},
                'crop': {
                  'suggestions': [{'id': 'c1', 'name': 'maize', 'scientific_name': 'Zea mays', 'probability': 0.9}],
                },
                'disease': {
                  'suggestions': [
                    {'id': 'd1', 'name': 'Gray leaf spot', 'scientific_name': 'Cercospora zeae-maydis', 'probability': 0.71},
                    {'id': 'd2', 'name': 'Northern leaf blight', 'probability': 0.12},
                  ],
                },
              },
            }),
            201);
      });
      final p = KindwiseProvider('kw-key', client: client);
      final r = await p.identify(['AAAA'], latitude: -17.831234, longitude: 31.04);
      expect(sent.url.toString(), 'https://crop.kindwise.com/api/v1/identification');
      expect(sent.headers['Api-Key'], 'kw-key');
      final body = jsonDecode(sent.body) as Map;
      expect(body['images'], ['AAAA']);
      expect(body['latitude'], -17.83, reason: 'rounded before it leaves the server');
      expect(r.isPlantProbability, 0.98);
      expect(r.candidates.first.label, 'Gray leaf spot');
      expect(r.candidates.first.providerId, 'd1');
      expect(r.crops.single.label, 'maize');
    });

    test('Plantix is a named slot without an implementation', () {
      expect(() => PlantixProvider(null).identify(['A']), throwsA(isA<ProviderUnavailable>()));
    });
  });

  group('CSV import', () {
    test('quoted fields, commas and escaped quotes', () {
      final rows = parseCsv('a,b\n"x, y","say ""hi"""\n');
      expect(rows[1], ['x, y', 'say "hi"']);
    });

    test('FAQ sheet -> faq.json entries', () {
      final faq = faqFromCsv('id,question,answer,tags,crop,source_file,source_page\n'
          'q1,When?,At flowering.,gypsum;groundnut,groundnuts,Agronomy-Manual.pdf,41\n');
      final e = (faq['entries'] as List).single as Map;
      expect(e['tags'], ['gypsum', 'groundnut']);
      expect(e['source'], {'file': 'Agronomy-Manual.pdf', 'page': 41});
      expect(validateContent('faq', faq), isEmpty);
    });
  });
}
