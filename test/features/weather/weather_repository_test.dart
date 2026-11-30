import 'package:easy_farm/core/storage/json_store.dart';
import 'package:easy_farm/features/weather/data/weather_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  late MemoryJsonStore store;
  late FakeWeatherSource source;
  late DateTime now;

  CachedWeatherRepository repo() => CachedWeatherRepository(source: source, store: store, clock: () => now);
  Future<WeatherData> load({bool force = false}) => repo().load(latitude: -17.82, longitude: 31.05, forceRefresh: force);

  setUp(() {
    store = MemoryJsonStore();
    source = FakeWeatherSource();
    now = DateTime(2026, 11, 20, 10);
  });

  test('first load fetches and caches with a timestamp', () async {
    final data = await load();
    expect(source.calls, 1);
    expect(data.fromCache, isFalse);
    expect(data.fetchedAt, now);
    expect(data.seasonal, isNotNull);
    expect(store.data.keys.single, startsWith('weather_v1:'));
  });

  test('uses the cache for up to 3 hours without a network call', () async {
    await load();
    now = now.add(const Duration(hours: 2, minutes: 59));
    final data = await load();
    expect(source.calls, 1);
    expect(data.fromCache, isTrue);
  });

  test('refreshes after 3 hours, or at once when the farmer pulls to refresh', () async {
    await load();
    now = now.add(const Duration(minutes: 10));
    await load(force: true);
    expect(source.calls, 2);
    now = now.add(const Duration(hours: 3));
    await load();
    expect(source.calls, 3);
  });

  test('offline: returns the cached data marked stale, with its age', () async {
    await load();
    source.fail = true;
    now = now.add(const Duration(hours: 5));
    final data = await load();
    expect(data.isStale, isTrue);
    expect(data.fromCache, isTrue);
    expect(now.difference(data.fetchedAt).inHours, 5);
    expect(data.forecast.daily, hasLength(30));
  });

  test('offline with no cache throws WeatherUnavailable', () async {
    source.fail = true;
    expect(load(), throwsA(isA<WeatherUnavailable>()));
  });

  test('a broken cache counts as no cache', () async {
    await store.write(CachedWeatherRepository.cacheKey(-17.82, 31.05), {'nonsense': true});
    final data = await load();
    expect(data.fromCache, isFalse);
  });
}
