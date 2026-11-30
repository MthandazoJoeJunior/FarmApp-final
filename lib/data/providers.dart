import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/settings_store.dart';
import 'models/crop.dart';
import 'models/region.dart';
import 'repositories/crop_repository.dart';
import 'repositories/region_repository.dart';

final assetBundleProvider = Provider<AssetBundle>((ref) => rootBundle);

final cropRepositoryProvider =
    Provider<CropRepository>((ref) => CropRepository(ref.watch(assetBundleProvider)));

final regionRepositoryProvider =
    Provider<RegionRepository>((ref) => RegionRepository(ref.watch(assetBundleProvider)));

final cropCatalogProvider =
    FutureProvider<CropCatalog>((ref) => ref.watch(cropRepositoryProvider).load());

final regionCatalogProvider =
    FutureProvider<RegionCatalog>((ref) => ref.watch(regionRepositoryProvider).load());

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(appConfigProvider)));

final settingsStoreProvider = Provider<SettingsStore>((ref) => SettingsStore());
