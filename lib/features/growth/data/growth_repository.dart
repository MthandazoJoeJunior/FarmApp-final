import '../../../core/storage/json_store.dart';
import '../domain/growth_models.dart';

/// All plantings and growth scans on the phone.
class GrowthState {
  const GrowthState({this.plantings = const [], this.scans = const []});

  final List<Planting> plantings;
  final List<GrowthScan> scans;

  Planting? planting(String id) {
    for (final p in plantings) {
      if (p.id == id) return p;
    }
    return null;
  }

  GrowthScan? scan(String id) {
    for (final s in scans) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Scans of one planting, oldest first.
  List<GrowthScan> scansFor(String plantingId) =>
      [for (final s in scans) if (s.plantingId == plantingId) s]..sort((a, b) => a.date.compareTo(b.date));

  GrowthScan? latestFor(String plantingId) {
    final list = scansFor(plantingId);
    return list.isEmpty ? null : list.last;
  }
}

/// Stores plantings and scans as JSON in the [JsonStore] (Hive on the phone).
class GrowthRepository {
  GrowthRepository(this.store);

  final JsonStore store;
  static const plantingsKey = 'growth_plantings_v1';
  static const scansKey = 'growth_scans_v1';

  Future<GrowthState> load() async {
    final p = await store.read(plantingsKey);
    final s = await store.read(scansKey);
    return GrowthState(
      plantings: [
        if (p is List)
          for (final e in p) Planting.fromJson((e as Map).cast<String, dynamic>()),
      ],
      scans: [
        if (s is List)
          for (final e in s) GrowthScan.fromJson((e as Map).cast<String, dynamic>()),
      ],
    );
  }

  Future<void> save(GrowthState state) async {
    await store.write(plantingsKey, [for (final p in state.plantings) p.toJson()]);
    await store.write(scansKey, [for (final s in state.scans) s.toJson()]);
  }
}
