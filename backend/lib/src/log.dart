import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Keys that must never appear in logs.
const _personal = {'name', 'phone', 'email', 'contact', 'whatsapp', 'address', 'install_id', 'images', 'image', 'content', 'messages', 'text'};

/// Removes personal data and rounds coordinates to 2 decimals (~1 km).
Object? redact(Object? value) {
  if (value is Map) {
    return {
      for (final e in value.entries)
        if (!_personal.contains('${e.key}'.toLowerCase()))
          '${e.key}': switch ('${e.key}'.toLowerCase()) {
            'lat' || 'lon' || 'latitude' || 'longitude' => e.value is num ? ((e.value as num) * 100).round() / 100 : null,
            _ => redact(e.value),
          },
    };
  }
  if (value is List) return [for (final v in value) redact(v)];
  return value;
}

/// Short, one-way id for a device: logs can group requests without knowing
/// which phone sent them.
String deviceRef(String? deviceId) =>
    deviceId == null ? '-' : sha256.convert(utf8.encode('log:$deviceId')).toString().substring(0, 12);

/// One JSON object per line on stdout (Cloud Logging reads it as structured logs).
class Log {
  Log({void Function(String line)? sink}) : _sink = sink ?? stdout.writeln;

  final void Function(String line) _sink;

  void info(String event, [Map<String, Object?> fields = const {}]) => _write('INFO', event, fields);
  void warn(String event, [Map<String, Object?> fields = const {}]) => _write('WARNING', event, fields);
  void error(String event, [Map<String, Object?> fields = const {}]) => _write('ERROR', event, fields);

  void _write(String severity, String event, Map<String, Object?> fields) => _sink(jsonEncode({
        'time': DateTime.now().toUtc().toIso8601String(),
        'severity': severity,
        'event': event,
        ...?(redact(fields) as Map<String, Object?>?),
      }));
}
