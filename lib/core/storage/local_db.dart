import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Offline storage on the phone (Hive). Boxes hold JSON so no code generation is needed.
abstract final class LocalDb {
  /// Farms, rain gauge readings, cached weather, alert state (see JsonStore).
  static const appDataBox = 'app_data';
  static const cropCacheBox = 'crop_cache';
  static const seedCatalogueBox = 'seed_catalogue';
  static const scanHistoryBox = 'scan_history';

  static Future<void>? _init;

  static Future<void> init() => _init ??= Hive.initFlutter('easy_farm');
}
