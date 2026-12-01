import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../sse.dart';
import 'llm.dart';

/// Claude through the Messages API over HTTPS (Dart has no official Anthropic
/// SDK). Defaults: Claude Opus 5.5, adaptive thinking (the model's default),
/// effort per route from config, and server-side refusal fallbacks
/// (`fallbacks: "default"`) so a safety decline is retried on Anthropic's
/// recommended model instead of failing.
class AnthropicProvider implements LlmProvider {
  AnthropicProvider({
    required this.apiKey,
    this.model = 'claude-opus-5-5',
    this.chatEffort = 'low',
    this.visionEffort = 'medium',
    this.baseUrl = 'https://api.anthropic.com',
    http.Client? client,
    this.timeout = const Duration(seconds: 60),
  }) : _http = client ?? http.Client();

  final String apiKey;
  final String model;
  final String chatEffort;
  final String visionEffort;
  final String baseUrl;
  final Duration timeout;
  final http.Client _http;

  @override
  String get name => 'anthropic:$model';

  Map<String, String> get _headers => {
        'content-type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': '2026-10-21',
        'anthropic-beta': 'server-side-fallback-2026-07-01',
      };

  Map<String, Object?> _part(LlmPart p) => switch (p) {
        LlmText(:final text) => {'type': 'text', 'text': text},
        LlmImage(:final base64, :final mediaType) => {
            'type': 'image',
            'source': {'type': 'base64', 'media_type': mediaType, 'data': base64},
          },
      };

  LlmUsage _usage(Map<String, dynamic>? u) => LlmUsage(
        inputTokens: ((u?['input_tokens'] as num?) ?? 0).toInt() +
            ((u?['cache_read_input_tokens'] as num?) ?? 0).toInt() +
            ((u?['cache_creation_input_tokens'] as num?) ?? 0).toInt(),
        outputTokens: ((u?['output_tokens'] as num?) ?? 0).toInt(),
      );

  @override
  Future<({Map<String, dynamic> json, LlmUsage usage})> json({
    required String system,
    required List<LlmPart> content,
    required Map<String, dynamic> schema,
  }) async {
    final body = {
      'model': model,
      'max_tokens': 16000,
      'system': system,
      'messages': [
        {'role': 'user', 'content': [for (final p in content) _part(p)]},
      ],
      'output_config': {
        'effort': visionEffort,
        'format': {'type': 'json_schema', 'schema': schema},
      },
      'fallbacks': 'default',
    };
    final res = await _http
        .post(Uri.parse('$baseUrl/v1/messages'), headers: _headers, body: jsonEncode(body))
        .timeout(timeout);
    if (res.statusCode != 200) throw LlmError(_errorText(res.body), status: res.statusCode);
    final msg = jsonDecode(res.body) as Map<String, dynamic>;
    // Always check stop_reason before reading content.
    if (msg['stop_reason'] == 'refusal') {
      throw LlmRefused((msg['stop_details'] as Map?)?['category'] as String?);
    }
    if (msg['stop_reason'] == 'max_tokens') throw const LlmError('Answer was cut off (max_tokens)');
    final text = [
      for (final b in (msg['content'] as List? ?? const []))
        if ((b as Map)['type'] == 'text') b['text'] as String,
    ].join();
    final Object? parsed;
    try {
      parsed = jsonDecode(text);
    } on FormatException {
      throw const LlmError('Model output was not JSON');
    }
    if (parsed is! Map<String, dynamic>) throw const LlmError('Model output was not a JSON object');
    return (json: parsed, usage: _usage(msg['usage'] as Map<String, dynamic>?));
  }

  @override
  Stream<LlmStreamEvent> stream({required String system, required List<LlmMessage> messages}) async* {
    final req = http.Request('POST', Uri.parse('$baseUrl/v1/messages'))
      ..headers.addAll(_headers)
      ..body = jsonEncode({
        'model': model,
        'max_tokens': 16000,
        'stream': true,
        'system': system,
        'messages': [for (final m in messages) {'role': m.role, 'content': m.content}],
        'output_config': {'effort': chatEffort},
        'fallbacks': 'default',
      });
    final res = await _http.send(req).timeout(timeout);
    if (res.statusCode != 200) {
      throw LlmError(_errorText(await res.stream.bytesToString()), status: res.statusCode);
    }
    var input = 0;
    var output = 0;
    String? stop;
    await for (final e in parseSse(res.stream.transform(utf8.decoder))) {
      final data = jsonDecode(e.data) as Map<String, dynamic>;
      switch (e.event) {
        case 'message_start':
          input = _usage((data['message'] as Map?)?['usage'] as Map<String, dynamic>?).inputTokens;
        case 'content_block_delta':
          final delta = data['delta'] as Map?;
          // Only answer text goes to the farmer; thinking deltas are skipped.
          if (delta?['type'] == 'text_delta') yield LlmDelta(delta!['text'] as String);
        case 'message_delta':
          stop = (data['delta'] as Map?)?['stop_reason'] as String? ?? stop;
          output = (((data['usage'] as Map?)?['output_tokens'] as num?) ?? output).toInt();
        case 'error':
          throw LlmError('${(data['error'] as Map?)?['message'] ?? 'stream error'}');
      }
    }
    if (stop == 'refusal') throw const LlmRefused();
    yield LlmDone(LlmUsage(inputTokens: input, outputTokens: output), stopReason: stop);
  }

  String _errorText(String body) {
    try {
      return '${((jsonDecode(body) as Map)['error'] as Map?)?['message'] ?? body}';
    } catch (_) {
      return body.length > 200 ? body.substring(0, 200) : body;
    }
  }
}
