import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/json_store.dart';
import '../../data/providers.dart';
import 'data/farm_repository.dart';
import 'data/location_service.dart';
import 'domain/district.dart';
import 'domain/farm.dart';

final jsonStoreProvider = Provider<JsonStore>((ref) => HiveJsonStore());

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final locationServiceProvider = Provider<LocationService>((ref) => GeolocatorLocationService());

final farmRepositoryProvider = Provider<FarmRepository>((ref) => FarmRepository(ref.watch(jsonStoreProvider)));

final districtsProvider = FutureProvider<List<District>>((ref) async {
  final raw = await ref.watch(assetBundleProvider).loadString('assets/data/districts.json');
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return [for (final d in json['districts'] as List) District.fromJson(d as Map<String, dynamic>)];
});

final farmsProvider = AsyncNotifierProvider<FarmsController, FarmsState>(FarmsController.new);

class FarmsController extends AsyncNotifier<FarmsState> {
  FarmRepository get _repo => ref.read(farmRepositoryProvider);

  @override
  Future<FarmsState> build() => _repo.load();

  /// Adds or replaces [farm] and makes it the active farm.
  Future<void> save(Farm farm) async {
    final current = state.value ?? const FarmsState();
    final next = FarmsState(
      farms: [for (final f in current.farms) if (f.id != farm.id) f, farm],
      activeId: farm.id,
    );
    state = AsyncData(next);
    await _repo.save(next);
  }

  /// Saves the elevation reported by the weather service.
  Future<void> setElevation(String farmId, double elevation) async {
    final current = state.value;
    if (current == null) return;
    Farm? farm;
    for (final f in current.farms) {
      if (f.id == farmId) farm = f;
    }
    if (farm == null || farm.elevationM == elevation) return;
    await save(farm.copyWith(elevationM: elevation));
  }
}

/// The active farm, or null before the farmer sets a location.
final activeFarmProvider = Provider<AsyncValue<Farm?>>((ref) => ref.watch(farmsProvider).whenData((s) => s.active));
