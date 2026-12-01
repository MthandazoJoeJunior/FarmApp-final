/// Server-Sent Events: parsing (Anthropic stream) and writing (to the app).
library;

import 'dart:convert';

class SseEvent {
  const SseEvent(this.event, this.data);
  final String event;
  final String data;
}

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
        continue;
      } else if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        data.add(line.substring(5).trimLeft());
      }
    }
  }
  if (data.isNotEmpty) yield SseEvent(event, data.join('\n'));
}

/// One event in the format the app's `parseSse` reads.
List<int> sseBytes(String event, Map<String, Object?> data) => utf8.encode('event: $event\ndata: ${jsonEncode(data)}\n\n');
