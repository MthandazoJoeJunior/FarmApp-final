import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../core/network/api_client.dart';
import '../../data/content_cache.dart';
import '../../data/models/crop.dart';
import '../../data/models/region.dart';
import '../../data/providers.dart';
import '../farm/domain/district.dart';
import '../farm/farm_providers.dart';
import '../growth/domain/growth_benchmarks.dart';
import '../growth/domain/growth_rules.dart';
import '../growth/growth_providers.dart';
import '../health/domain/crop_protection.dart';
import '../health/domain/health_interpretation.dart';
import '../health/domain/symptom_checker.dart';
import '../health/health_providers.dart';
import '../seeds/domain/seed_variety.dart';
import '../seeds/seed_providers.dart';
import '../support/experts.dart';
import '../support/faq.dart';
import '../support/support_providers.dart';
import '../weather/domain/weather_rules.dart';
import '../weather/weather_providers.dart';

/// Each downloadable file must parse with the app's own model before it
/// replaces the bundled copy.
final Map<String, void Function(Map<String, dynamic>)> contentValidators = {
  'crops': CropCatalog.fromJson,
  'regions': RegionCatalog.fromJson,
  'districts': (j) => [for (final d in j['districts'] as List) District.fromJson(d as Map<String, dynamic>)],
  'seed_varieties': SeedCatalog.fromJson,
  'growth_benchmarks': GrowthBenchmarks.fromJson,
  'growth_rules': GrowthRules.fromJson,
  'weather_rules': WeatherRules.new,
  'experts': ExpertDirectory.fromJson,
  'faq': FaqCatalog.fromJson,
  'links': UsefulLinks.fromJson,
  'disease_label_map': DiseaseLabelMap.fromJson,
  'health_followups': FollowUpLibrary.fromJson,
  'crop_protection': CropProtection.fromJson,
  'symptoms': SymptomCatalog.fromJson,
};

final contentCacheProvider = Provider<ContentCache>((ref) => ContentCache(ref.watch(jsonStoreProvider)));

/// Checks /v1/content/manifest and downloads newer files. Returns the names
/// that changed. Anything wrong (offline, bad hash, bad JSON) keeps what the
/// phone already has.
Future<List<String>> checkForContentUpdates(ApiClient api, ContentCache cache) async {
  if (!api.config.live) return const [];
  final Response<Map<String, dynamic>> res;
  try {
    res = await api.get<Map<String, dynamic>>('/v1/content/manifest');
  } catch (_) {
    return const [];
  }
  final files = ((res.data?['files'] as Map?) ?? const {}).cast<String, dynamic>();
  final local = await cache.index();
  final changed = <String>[];
  for (final MapEntry(key: name, value: info) in files.entries) {
    if (!contentValidators.containsKey(name) || info is! Map) continue;
    final revision = (info['revision'] as num?)?.toInt() ?? 0;
    final localRev = ((local[name] as Map?)?['revision'] as num?)?.toInt() ?? 0;
    if (revision <= localRev) continue;
    try {
      final file = await api.dio.get<List<int>>(
        '/v1/content/$name',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = file.data!;
      final sha = sha256.convert(bytes).toString();
      if (sha != info['sha256']) continue;
      final text = utf8.decode(bytes);
      contentValidators[name]!(jsonDecode(text) as Map<String, dynamic>);
      await cache.save(name, text, revision, sha);
      changed.add(name);
    } catch (_) {
      // Keep the current copy; try again next start.
    }
  }
  return changed;
}

/// Runs the content check once, in the background, a few seconds after start,
/// then reloads the data that changed.
final contentUpdateRunnerProvider = Provider<void>((ref) {
  final api = ref.watch(apiClientProvider);
  if (!api.config.live) return;
  final timer = Timer(const Duration(seconds: 5), () async {
    final changed = await checkForContentUpdates(api, ref.read(contentCacheProvider));
    if (changed.isEmpty) return;
    final providers = <String, ProviderOrFamily>{
      'crops': cropCatalogProvider,
      'regions': regionCatalogProvider,
      'districts': districtsProvider,
      'seed_varieties': seedCatalogProvider,
      'growth_benchmarks': growthBenchmarksProvider,
      'growth_rules': growthRulesProvider,
      'weather_rules': weatherRulesProvider,
      'experts': expertDirectoryProvider,
      'faq': faqProvider,
      'links': usefulLinksProvider,
      'disease_label_map': diseaseLabelMapProvider,
      'health_followups': followUpLibraryProvider,
      'crop_protection': cropProtectionProvider,
      'symptoms': symptomCatalogProvider,
    };
    for (final name in changed) {
      if (providers[name] case final p?) ref.invalidate(p);
    }
  });
  ref.onDispose(timer.cancel);
});
