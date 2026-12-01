import 'llm.dart';

/// Stand-in model for tests and local runs without a key (`LLM_PROVIDER=fake`).
/// JSON calls return [jsonReply] (or the result of [onJson]); streams split
/// [streamReply] into words.
class FakeLlm implements LlmProvider {
  FakeLlm({this.jsonReply = const {}, this.streamReply = 'This is a test answer.', this.onJson, this.onStream});

  Map<String, dynamic> jsonReply;
  String streamReply;
  Map<String, dynamic> Function(String system, List<LlmPart> content)? onJson;
  String Function(String system, List<LlmMessage> messages)? onStream;

  /// What the handlers sent, for assertions.
  final systems = <String>[];
  final contents = <List<LlmPart>>[];
  final conversations = <List<LlmMessage>>[];
  bool refuse = false;

  @override
  String get name => 'fake';

  @override
  Future<({Map<String, dynamic> json, LlmUsage usage})> json({
    required String system,
    required List<LlmPart> content,
    required Map<String, dynamic> schema,
  }) async {
    systems.add(system);
    contents.add(content);
    if (refuse) throw const LlmRefused('test');
    return (json: onJson?.call(system, content) ?? jsonReply, usage: const LlmUsage(inputTokens: 1000, outputTokens: 200));
  }

  @override
  Stream<LlmStreamEvent> stream({required String system, required List<LlmMessage> messages}) async* {
    systems.add(system);
    conversations.add(messages);
    if (refuse) throw const LlmRefused('test');
    final text = onStream?.call(system, messages) ?? streamReply;
    for (final w in text.split(RegExp(r'(?<= )'))) {
      yield LlmDelta(w);
    }
    yield const LlmDone(LlmUsage(inputTokens: 2000, outputTokens: 150), stopReason: 'end_turn');
  }
}
