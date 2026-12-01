import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/device_auth.dart';
import '../core/network/mock_backend.dart';
import '../core/network/outbox.dart';
import '../core/storage/json_store.dart';
import 'content_cache.dart';
import 'models/crop.dart';
import 'models/region.dart';
import 'repositories/crop_repository.dart';
import 'repositories/region_repository.dart';

/// App data: downloaded content when newer, bundled assets otherwise.
final assetBundleProvider =
    Provider<AssetBundle>((ref) => ContentAssetBundle(rootBundle, ContentCache(ref.watch(jsonStoreProvider))));

final cropRepositoryProvider =
    Provider<CropRepository>((ref) => CropRepository(ref.watch(assetBundleProvider)));

final regionRepositoryProvider =
    Provider<RegionRepository>((ref) => RegionRepository(ref.watch(assetBundleProvider)));

final cropCatalogProvider =
    FutureProvider<CropCatalog>((ref) => ref.watch(cropRepositoryProvider).load());

final regionCatalogProvider =
    FutureProvider<RegionCatalog>((ref) => ref.watch(regionRepositoryProvider).load());

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());

/// Feedback, ratings and deletions waiting to reach the server.
final outboxProvider = Provider<Outbox>((ref) => Outbox(ref.watch(jsonStoreProvider), ref.watch(apiClientProvider)));

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(
      ref.watch(appConfigProvider),
      mocks: buildMockBackend(),
      deviceAuth: DeviceAuth(ref.watch(jsonStoreProvider)),
    ));
