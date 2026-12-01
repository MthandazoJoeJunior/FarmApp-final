// Golden responses shared with the app (../contract/). The app's tests parse
// the same files with the app's own parsers, so the two cannot drift apart.
// Regenerate after an intended change:  UPDATE_CONTRACT=1 dart test test/contract_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:easy_farm_backend/easy_farm_backend.dart';
import 'package:test/test.dart';

import 'server_test.dart' show Harness, healthyModelAnswer, jpeg;

final update = Platform.environment['UPDATE_CONTRACT'] == '1';

void golden(String name, String actual) {
  final f = File('../contract/$name');
  if (update || !f.existsSync()) {
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(actual);
    return;
  }
  expect(actual, f.readAsStringSync(), reason: 'contract/$name changed: rerun with UPDATE_CONTRACT=1 and update the app');
}

String pretty(Object? json) => '${const JsonEncoder.withIndent('  ').convert(json)}\n';

void main() {
  test('POST /v1/vision/health', () async {
    final h = Harness();
    final token = await h.register();
    h.disease.result = const DiseaseResult(isPlantProbability: 0.97, candidates: [
      Candidate('Common rust', 0.48, providerId: 'puccinia_sorghi'),
      Candidate('Southern rust', 0.44, providerId: 'puccinia_polysora'),
    ]);
    h.llm.jsonReply = healthyModelAnswer(['Common rust', 'Southern rust']);
    final r = await h.call('POST', '/v1/vision/health', body: {'images': [jpeg], 'crop': 'maize'}, headers: {'x-device-token': token});
    golden('vision_health_response.json', pretty(await h.jsonOf(r)));
  });

  test('POST /v1/vision/growth', () async {
    final h = Harness();
    final token = await h.register();
    h.llm.jsonReply = {
      'reference_found': true,
      'reference_box': [162, 440, 198, 680],
      'plant_base_xy': [360, 680],
      'plant_top_xy': [360, 470],
      'leaf_count_estimate': 4,
      'confidence': 0.72,
    };
    final r = await h.call('POST', '/v1/vision/growth',
        body: {'image_jpeg_base64': jpeg, 'width': 600, 'height': 800, 'crop': 'maize', 'reference': 'ruler30'},
        headers: {'x-device-token': token});
    golden('vision_growth_response.json', pretty(await h.jsonOf(r)));
  });

  test('POST /v1/chat (Server-Sent Events)', () async {
    final h = Harness();
    final token = await h.register();
    await h.services.content.publish('faq', json: jsonDecode(File('../assets/data/faq.json').readAsStringSync()));
    h.llm.streamReply = 'Put gypsum on at flowering. Source: Seed Co Farmers Guide – Grain Crops, p. 41';
    final r = await h.call('POST', '/v1/chat',
        body: {'messages': [{'role': 'user', 'content': 'When do I put gypsum on groundnuts?'}], 'context': {'region': 'IV'}},
        headers: {'x-device-token': token});
    golden('chat_stream.txt', await r.readAsString());
  });

  test('GET /v1/content/manifest', () async {
    final h = Harness();
    await h.services.content.publish('faq', json: jsonDecode(File('../assets/data/faq.json').readAsStringSync()));
    final m = await h.jsonOf(await h.call('GET', '/v1/content/manifest'));
    // Hash and size depend on the bundled file; keep the shape stable.
    final f = (m['files'] as Map)['faq'] as Map;
    f['sha256'] = '<sha256 of the file bytes>';
    f['size'] = 0;
    golden('content_manifest.json', pretty(m));
  });

  test('error body', () async {
    final h = Harness();
    final r = await h.call('POST', '/v1/chat', body: {'messages': []});
    golden('error_response.json', pretty(await h.jsonOf(r)));
  });
}
