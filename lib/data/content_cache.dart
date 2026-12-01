import 'package:flutter/services.dart';

import '../core/storage/json_store.dart';

/// Content files the backend can update (same names as assets/data).
const updatableContent = {
  'crops',
  'regions',
  'districts',
  'seed_varieties',
  'growth_benchmarks',
  'growth_rules',
  'weather_rules',
  'experts',
  'faq',
  'links',
  'disease_label_map',
  'health_followups',
  'crop_protection',
  'symptoms',
};

/// Downloaded content files, stored on the phone.
class ContentCache {
  ContentCache(this.store);

  final JsonStore store;
  static const indexKey = 'content_index_v1';
  static String fileKey(String name) => 'content_file_v1:$name';

  Future<Map<String, dynamic>> index() async => ((await store.read(indexKey)) as Map?)?.cast<String, dynamic>() ?? {};

  Future<String?> read(String name) async => await store.read(fileKey(name)) as String?;

  Future<void> save(String name, String text, int revision, String sha) async {
    await store.write(fileKey(name), text);
    await store.write(indexKey, {...await index(), name: {'revision': revision, 'sha256': sha}});
  }
}

/// Reads `assets/data/NAME.json` from the download cache when a newer version
/// was downloaded, otherwise from the app bundle. Images and fonts always come
/// from the bundle.
class ContentAssetBundle extends CachingAssetBundle {
  ContentAssetBundle(this.base, this.cache);

  final AssetBundle base;
  final ContentCache cache;

  static String? nameOf(String key) {
    final m = RegExp(r'^assets/data/([a-z_]+)\.json$').firstMatch(key);
    return m == null || !updatableContent.contains(m[1]) ? null : m[1];
  }

  @override
  Future<ByteData> load(String key) => base.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final name = nameOf(key);
    if (name != null) {
      final downloaded = await this.cache.read(name);
      if (downloaded != null) return downloaded;
    }
    return base.loadString(key, cache: cache);
  }
}
