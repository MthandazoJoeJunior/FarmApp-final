import 'dart:convert';
import 'dart:io';

/// Small key/value + blob storage. One JSON file per key on disk; a memory
/// version for tests. Enough for one Cloud Run instance with a mounted volume;
/// swap for Firestore/Postgres when running several instances (docs/BACKEND.md).
abstract class Store {
  Future<Object?> read(String key);
  Future<void> write(String key, Object? value);
  Future<void> delete(String key);

  /// Keys starting with [prefix].
  Future<List<String>> keys(String prefix);

  Future<void> writeBytes(String key, List<int> bytes);
  Future<List<int>?> readBytes(String key);

  /// Appends one JSON line (feedback logs).
  Future<void> appendLine(String key, Map<String, Object?> line);
}

class MemoryStore implements Store {
  final json = <String, String>{};
  final blobs = <String, List<int>>{};

  @override
  Future<Object?> read(String key) async => json[key] == null ? null : jsonDecode(json[key]!);

  @override
  Future<void> write(String key, Object? value) async => json[key] = jsonEncode(value);

  @override
  Future<void> delete(String key) async {
    json.remove(key);
    blobs.remove(key);
  }

  @override
  Future<List<String>> keys(String prefix) async =>
      [...json.keys, ...blobs.keys].where((k) => k.startsWith(prefix)).toSet().toList()..sort();

  @override
  Future<void> writeBytes(String key, List<int> bytes) async => blobs[key] = bytes;

  @override
  Future<List<int>?> readBytes(String key) async => blobs[key];

  @override
  Future<void> appendLine(String key, Map<String, Object?> line) async {
    final list = [...?(await read(key) as List?), line];
    await write(key, list);
  }
}

class FileStore implements Store {
  FileStore(this.root);

  final String root;

  File _file(String key) {
    if (key.contains('..')) throw ArgumentError('bad key');
    return File('$root/$key');
  }

  @override
  Future<Object?> read(String key) async {
    final f = _file('$key.json');
    return f.existsSync() ? jsonDecode(await f.readAsString()) : null;
  }

  @override
  Future<void> write(String key, Object? value) async {
    final f = _file('$key.json');
    await f.parent.create(recursive: true);
    // Write then rename, so a crash never leaves half a file.
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(value), flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<void> delete(String key) async {
    for (final f in [_file('$key.json'), _file(key)]) {
      if (f.existsSync()) await f.delete();
    }
    final d = Directory('$root/$key');
    if (d.existsSync()) await d.delete(recursive: true);
  }

  @override
  Future<List<String>> keys(String prefix) async {
    final dir = Directory(root);
    if (!dir.existsSync()) return const [];
    final out = <String>{};
    await for (final e in dir.list(recursive: true)) {
      if (e is! File) continue;
      var k = e.path.substring(root.length + 1).replaceAll('\\', '/');
      if (k.endsWith('.json')) k = k.substring(0, k.length - 5);
      if (k.endsWith('.jsonl')) k = k.substring(0, k.length - 6);
      if (k.startsWith(prefix)) out.add(k);
    }
    return out.toList()..sort();
  }

  @override
  Future<void> writeBytes(String key, List<int> bytes) async {
    final f = _file(key);
    await f.parent.create(recursive: true);
    await f.writeAsBytes(bytes, flush: true);
  }

  @override
  Future<List<int>?> readBytes(String key) async {
    final f = _file(key);
    return f.existsSync() ? f.readAsBytes() : null;
  }

  @override
  Future<void> appendLine(String key, Map<String, Object?> line) async {
    final f = _file('$key.jsonl');
    await f.parent.create(recursive: true);
    await f.writeAsString('${jsonEncode(line)}\n', mode: FileMode.append, flush: true);
  }
}
