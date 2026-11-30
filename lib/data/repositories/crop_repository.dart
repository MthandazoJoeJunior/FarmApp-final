import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/crop.dart';

/// Reads crop guides from `assets/data/crops.json` (bundled, works offline).
class CropRepository {
  CropRepository(this._bundle);

  static const assetPath = 'assets/data/crops.json';

  final AssetBundle _bundle;
  CropCatalog? _cache;

  Future<CropCatalog> load() async {
    return _cache ??= CropCatalog.fromJson(
      jsonDecode(await _bundle.loadString(assetPath)) as Map<String, dynamic>,
    );
  }
}
