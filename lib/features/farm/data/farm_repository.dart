import '../../../core/storage/json_store.dart';
import '../../weather/domain/weather_models.dart';
import '../domain/farm.dart';

/// All saved farms and which one is active. Several farms are stored so a
/// farm switcher can be added later; the app uses the active one today.
class FarmsState {
  const FarmsState({this.farms = const [], this.activeId});

  final List<Farm> farms;
  final String? activeId;

  Farm? get active {
    for (final f in farms) {
      if (f.id == activeId) return f;
    }
    return farms.isEmpty ? null : farms.first;
  }

  Map<String, dynamic> toJson() => {'active': activeId, 'farms': [for (final f in farms) f.toJson()]};

  factory FarmsState.fromJson(Map<String, dynamic> j) => FarmsState(
        activeId: j['active'] as String?,
        farms: [for (final f in (j['farms'] as List?) ?? const []) Farm.fromJson((f as Map).cast<String, dynamic>())],
      );
}

class FarmRepository {
  FarmRepository(this.store);

  final JsonStore store;
  static const key = 'farms_v1';

  Future<FarmsState> load() async {
    final raw = await store.read(key);
    return raw is Map ? FarmsState.fromJson(raw.cast<String, dynamic>()) : const FarmsState();
  }

  Future<void> save(FarmsState state) => store.write(key, state.toJson());
}

/// The farmer's own rain gauge readings, per farm.
class RainGaugeRepository {
  RainGaugeRepository(this.store);

  final JsonStore store;
  static String key(String farmId) => 'rain_gauge_v1:$farmId';

  Future<List<RainGaugeReading>> load(String farmId) async {
    final raw = await store.read(key(farmId));
    if (raw is! List) return const [];
    return [for (final r in raw) RainGaugeReading.fromJson((r as Map).cast<String, dynamic>())]
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Adds or replaces the reading for that day.
  Future<List<RainGaugeReading>> put(String farmId, RainGaugeReading reading) async {
    final list = [...await load(farmId)]..removeWhere((r) => dateOnly(r.date) == dateOnly(reading.date));
    list.add(reading);
    list.sort((a, b) => b.date.compareTo(a.date));
    await store.write(key(farmId), [for (final r in list) r.toJson()]);
    return list;
  }

  Future<List<RainGaugeReading>> remove(String farmId, DateTime date) async {
    final list = [...await load(farmId)]..removeWhere((r) => dateOnly(r.date) == dateOnly(date));
    await store.write(key(farmId), [for (final r in list) r.toJson()]);
    return list;
  }
}
