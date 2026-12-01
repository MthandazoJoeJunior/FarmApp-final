/// The vision/chat model behind the backend. Which one is used is a config
/// value (`LLM_PROVIDER`); handlers only see this interface.
library;

class LlmUsage {
  const LlmUsage({this.inputTokens = 0, this.outputTokens = 0});
  final int inputTokens;
  final int outputTokens;

  double costUsd(double inPerMTok, double outPerMTok) => inputTokens / 1e6 * inPerMTok + outputTokens / 1e6 * outPerMTok;
}

sealed class LlmPart {
  const LlmPart();
}

class LlmText extends LlmPart {
  const LlmText(this.text);
  final String text;
}

/// A JPEG/PNG photo, base64 without a data: prefix.
class LlmImage extends LlmPart {
  const LlmImage(this.base64, {this.mediaType = 'image/jpeg'});
  final String base64;
  final String mediaType;
}

class LlmMessage {
  const LlmMessage(this.role, this.content);

  /// `user` or `assistant`.
  final String role;
  final String content;
}

sealed class LlmStreamEvent {
  const LlmStreamEvent();
}

class LlmDelta extends LlmStreamEvent {
  const LlmDelta(this.text);
  final String text;
}

class LlmDone extends LlmStreamEvent {
  const LlmDone(this.usage, {this.stopReason});
  final LlmUsage usage;
  final String? stopReason;
}

/// The model declined (safety). Handlers answer with a polite fallback.
class LlmRefused implements Exception {
  const LlmRefused([this.category]);
  final String? category;
  @override
  String toString() => 'LlmRefused($category)';
}

class LlmError implements Exception {
  const LlmError(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => 'LlmError($status): $message';
}

abstract class LlmProvider {
  String get name;

  /// One answer constrained to [schema] (JSON Schema, all objects closed).
  Future<({Map<String, dynamic> json, LlmUsage usage})> json({
    required String system,
    required List<LlmPart> content,
    required Map<String, dynamic> schema,
  });

  /// Streamed plain-text reply.
  Stream<LlmStreamEvent> stream({required String system, required List<LlmMessage> messages});
}
