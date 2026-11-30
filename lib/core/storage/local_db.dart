import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Offline storage for larger data: cached crop guides, seed catalogue, scan history.
///
/// Boxes hold plain JSON maps so no code generation is needed.
/// Nothing writes to these boxes yet; later features will.
abstract final class LocalDb {
  static const cropCacheBox = 'crop_cache';
  static const seedCatalogueBox = 'seed_catalogue';
  static const scanHistoryBox = 'scan_history';

  static bool _initialised = false;

  static Future<void> init() async {
    if (_initialised) return;
    await Hive.initFlutter('easy_farm');
    _initialised = true;
  }

  static Future<Box<Map<dynamic, dynamic>>> open(String name) async {
    await init();
    return Hive.openBox<Map<dynamic, dynamic>>(name);
  }
}
