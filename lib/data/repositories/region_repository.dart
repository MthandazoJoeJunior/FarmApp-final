import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/region.dart';

/// Reads regions and recommendations from `assets/data/regions.json`.
class RegionRepository {
  RegionRepository(this._bundle);

  static const assetPath = 'assets/data/regions.json';

  final AssetBundle _bundle;
  RegionCatalog? _cache;

  Future<RegionCatalog> load() async {
    return _cache ??= RegionCatalog.fromJson(
      jsonDecode(await _bundle.loadString(assetPath)) as Map<String, dynamic>,
    );
  }
}
