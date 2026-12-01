import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Something the farmer was looking at when they opened the chat, e.g. a
/// growth check. The chat (Prompt 7) sends it along with the first question.
class ChatContext {
  const ChatContext({required this.title, required this.summary, this.scanId});

  final String title;
  final String summary;

  /// Growth scan the question is about, if any.
  final String? scanId;
}

final chatContextProvider = NotifierProvider<ChatContextController, ChatContext?>(ChatContextController.new);

class ChatContextController extends Notifier<ChatContext?> {
  @override
  ChatContext? build() => null;

  void set(ChatContext? context) => state = context;
}
