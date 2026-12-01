import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'local_db.dart';

/// The app's JSON store (Hive on the phone; tests override it).
final jsonStoreProvider = Provider<JsonStore>((ref) => HiveJsonStore());

/// Tiny key/value store for JSON values (cached weather, farms, rain gauge).
abstract class JsonStore {
  Future<Object?> read(String key);
  Future<void> write(String key, Object? value);
  Future<void> delete(String key);

  /// Removes everything ("Delete my data").
  Future<void> clear();
}

/// Stores JSON strings in a Hive box on the phone.
class HiveJsonStore implements JsonStore {
  HiveJsonStore({this.boxName = LocalDb.appDataBox});

  final String boxName;
  Box<String>? _box;

  Future<Box<String>> _open() async {
    await LocalDb.init();
    return _box ??= await Hive.openBox<String>(boxName);
  }

  @override
  Future<Object?> read(String key) async {
    final raw = (await _open()).get(key);
    return raw == null ? null : jsonDecode(raw);
  }

  @override
  Future<void> write(String key, Object? value) async => (await _open()).put(key, jsonEncode(value));

  @override
  Future<void> delete(String key) async => (await _open()).delete(key);

  @override
  Future<void> clear() async => (await _open()).clear();
}

/// In-memory store for tests.
class MemoryJsonStore implements JsonStore {
  final Map<String, String> data = {};

  @override
  Future<Object?> read(String key) async => data[key] == null ? null : jsonDecode(data[key]!);

  @override
  Future<void> write(String key, Object? value) async => data[key] = jsonEncode(value);

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<void> clear() async => data.clear();
}
