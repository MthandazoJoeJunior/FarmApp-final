/// Chat messages and stream events. Pure Dart.
library;

enum ChatRole { user, assistant }

enum MessageStatus { streaming, done, error, offline }

/// A button under a reply that opens part of the app (or a web page).
class ChatAction {
  const ChatAction({required this.type, required this.route, required this.label});

  factory ChatAction.fromJson(Map<String, dynamic> j) =>
      ChatAction(type: j['type'] as String? ?? 'route', route: j['route'] as String, label: j['label'] as String);

  /// `route` (in-app path) or `url` (web page).
  final String type;
  final String route;
  final String label;

  Map<String, dynamic> toJson() => {'type': type, 'route': route, 'label': label};
}

/// A local FAQ or crop guide match, shown as a card when offline.
class LocalResult {
  const LocalResult({required this.kind, required this.title, required this.text, this.route, this.source});

  factory LocalResult.fromJson(Map<String, dynamic> j) => LocalResult(
        kind: j['kind'] as String,
        title: j['title'] as String,
        text: j['text'] as String,
        route: j['route'] as String?,
        source: j['source'] as String?,
      );

  /// `faq`, `guide` or `problem`.
  final String kind;
  final String title;
  final String text;
  final String? route;

  /// "Seed Co Maize Growers Guide, page 3" when known.
  final String? source;

  Map<String, dynamic> toJson() => {'kind': kind, 'title': title, 'text': text, 'route': route, 'source': source};
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.at,
    this.status = MessageStatus.done,
    this.actions = const [],
    this.sources = const [],
    this.rating,
    this.localResults = const [],
    this.demo = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        role: ChatRole.values.byName(j['role'] as String),
        text: j['text'] as String,
        at: DateTime.parse(j['at'] as String),
        // A reply cut off when the app closed is shown as an error, not as typing forever.
        status: switch (MessageStatus.values.byName(j['status'] as String)) {
          MessageStatus.streaming => MessageStatus.error,
          final s => s,
        },
        actions: [for (final a in (j['actions'] as List?) ?? const []) ChatAction.fromJson((a as Map).cast())],
        sources: [for (final s in (j['sources'] as List?) ?? const []) s as String],
        rating: j['rating'] as int?,
        localResults: [for (final r in (j['local'] as List?) ?? const []) LocalResult.fromJson((r as Map).cast())],
        demo: j['demo'] as bool? ?? false,
      );

  final String id;
  final ChatRole role;
  final String text;
  final DateTime at;
  final MessageStatus status;
  final List<ChatAction> actions;

  /// Ids of the crop/seed/rule/FAQ entries the reply used.
  final List<String> sources;

  /// Thumbs up (1) or down (-1).
  final int? rating;
  final List<LocalResult> localResults;

  /// Answered by the in-app mock, not the real assistant.
  final bool demo;

  bool get isUser => role == ChatRole.user;

  ChatMessage copyWith({
    String? text,
    MessageStatus? status,
    List<ChatAction>? actions,
    List<String>? sources,
    int? rating,
    bool clearRating = false,
    List<LocalResult>? localResults,
    bool? demo,
  }) =>
      ChatMessage(
        id: id,
        role: role,
        text: text ?? this.text,
        at: at,
        status: status ?? this.status,
        actions: actions ?? this.actions,
        sources: sources ?? this.sources,
        rating: clearRating ? null : (rating ?? this.rating),
        localResults: localResults ?? this.localResults,
        demo: demo ?? this.demo,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'text': text,
        'at': at.toIso8601String(),
        'status': status.name,
        'actions': [for (final a in actions) a.toJson()],
        'sources': sources,
        'rating': rating,
        'local': [for (final r in localResults) r.toJson()],
        'demo': demo,
      };
}

/// Only the last [maxTurns] turns (user + reply) of finished messages go to the server.
List<Map<String, String>> messagesForServer(List<ChatMessage> history, {int maxTurns = 10}) {
  final done = [
    for (final m in history)
      if (m.status == MessageStatus.done && m.text.trim().isNotEmpty) m,
  ];
  final last = done.length > maxTurns * 2 ? done.sublist(done.length - maxTurns * 2) : done;
  return [for (final m in last) {'role': m.isUser ? 'user' : 'assistant', 'content': m.text}];
}

/// Keeps the newest [max] messages for storage on the phone.
List<ChatMessage> trimHistory(List<ChatMessage> all, {int max = 50}) =>
    all.length <= max ? all : all.sublist(all.length - max);

// ------------------------------------------------------------------ events

sealed class ChatEvent {
  const ChatEvent();
}

/// A piece of the reply text.
class TokenEvent extends ChatEvent {
  const TokenEvent(this.text);
  final String text;
}

/// The end of a reply: deep links and the entries used.
class FinalEvent extends ChatEvent {
  const FinalEvent({this.actions = const [], this.sources = const [], this.demo = false});

  factory FinalEvent.fromJson(Map<String, dynamic> j) => FinalEvent(
        actions: [for (final a in (j['actions'] as List?) ?? const []) ChatAction.fromJson((a as Map).cast())],
        sources: [for (final s in (j['sources'] as List?) ?? const []) s as String],
        demo: j['mock'] as bool? ?? false,
      );

  final List<ChatAction> actions;
  final List<String> sources;
  final bool demo;
}

/// One Server-Sent Event: `event:` name and `data:` text.
class SseEvent {
  const SseEvent(this.event, this.data);
  final String event;
  final String data;
}

/// Splits a text stream into Server-Sent Events (blank line = end of event).
Stream<SseEvent> parseSse(Stream<String> chunks) async* {
  var buffer = '';
  var event = 'message';
  final data = <String>[];
  await for (final chunk in chunks) {
    buffer += chunk.replaceAll('\r\n', '\n');
    while (true) {
      final nl = buffer.indexOf('\n');
      if (nl < 0) break;
      final line = buffer.substring(0, nl);
      buffer = buffer.substring(nl + 1);
      if (line.isEmpty) {
        if (data.isNotEmpty) yield SseEvent(event, data.join('\n'));
        event = 'message';
        data.clear();
      } else if (line.startsWith(':')) {
        continue; // comment / keep-alive
      } else if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        data.add(line.substring(5).trimLeft());
      }
    }
  }
  if (data.isNotEmpty) yield SseEvent(event, data.join('\n'));
}
