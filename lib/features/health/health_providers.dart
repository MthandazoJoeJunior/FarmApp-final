import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/storage/json_store.dart';
import '../../data/models/crop.dart';
import '../../data/providers.dart';
import '../farm/farm_providers.dart';
import '../growth/data/photo_service.dart';
import '../growth/growth_providers.dart';
import '../support/experts.dart';
import '../weather/domain/weather_models.dart';
import '../weather/weather_providers.dart';
import '../../core/network/device_auth.dart';
import '../../core/network/outbox.dart';
import 'data/health_service.dart';
import 'data/share_service.dart';
import 'domain/crop_protection.dart';
import 'domain/health_interpretation.dart';
import 'domain/health_models.dart';
import 'domain/photo_quality.dart';
import 'domain/symptom_checker.dart';

Future<Map<String, dynamic>> _asset(Ref ref, String name) async =>
    jsonDecode(await ref.watch(assetBundleProvider).loadString('assets/data/$name.json')) as Map<String, dynamic>;

final diseaseLabelMapProvider =
    FutureProvider<DiseaseLabelMap>((ref) async => DiseaseLabelMap.fromJson(await _asset(ref, 'disease_label_map')));

final followUpLibraryProvider =
    FutureProvider<FollowUpLibrary>((ref) async => FollowUpLibrary.fromJson(await _asset(ref, 'health_followups')));

final cropProtectionProvider =
    FutureProvider<CropProtection>((ref) async => CropProtection.fromJson(await _asset(ref, 'crop_protection')));

final symptomCatalogProvider =
    FutureProvider<SymptomCatalog>((ref) async => SymptomCatalog.fromJson(await _asset(ref, 'symptoms')));

/// Bundled directory; a newer one can come from the backend (Prompt 8).
final expertDirectoryProvider =
    FutureProvider<ExpertDirectory>((ref) async => ExpertDirectory.fromJson(await _asset(ref, 'experts')));

final healthServiceProvider = Provider<HealthService>((ref) => ApiHealthService(ref.watch(apiClientProvider)));

/// True when the phone has a network connection; emits on every change.
final onlineProvider = StreamProvider<bool>((ref) async* {
  final c = Connectivity();
  bool online(List<ConnectivityResult> r) => r.any((x) => x != ConnectivityResult.none);
  yield online(await c.checkConnectivity());
  yield* c.onConnectivityChanged.map(online);
});

class HealthRepository {
  HealthRepository(this.store);

  final JsonStore store;
  static const scansKey = 'health_scans_v1';
  static const unmappedKey = 'health_unmapped_labels_v1';

  Future<List<HealthScan>> load() async {
    final raw = await store.read(scansKey);
    return [
      if (raw is List)
        for (final s in raw) HealthScan.fromJson((s as Map).cast<String, dynamic>()),
    ];
  }

  Future<void> save(List<HealthScan> scans) => store.write(scansKey, [for (final s in scans) s.toJson()]);

  /// Local log of labels that are not in disease_label_map.json yet.
  Future<void> logUnmapped(String cropId, Iterable<String> labels, DateTime at) async {
    final raw = await store.read(unmappedKey);
    final list = [if (raw is List) ...raw];
    for (final l in labels) {
      list.add({'crop': cropId, 'label': l, 'at': at.toIso8601String()});
    }
    await store.write(unmappedKey, list);
  }

  Future<List<Map<String, dynamic>>> unmappedLog() async {
    final raw = await store.read(unmappedKey);
    return [if (raw is List) for (final e in raw) (e as Map).cast<String, dynamic>()];
  }
}

final healthRepositoryProvider = Provider<HealthRepository>((ref) => HealthRepository(ref.watch(jsonStoreProvider)));

/// A new Health check before it is saved.
class HealthDraft {
  const HealthDraft({
    required this.cropId,
    required this.photos,
    this.plantingId,
    this.regionId,
    this.growthStage,
    this.weatherSummary,
    this.mockScenario,
    this.plantPhotoIndex,
  });

  final int? plantPhotoIndex;
  final String cropId;
  final List<PreparedPhoto> photos;
  final String? plantingId;
  final String? regionId;
  final String? growthStage;
  final String? weatherSummary;
  final String? mockScenario;
}

final healthProvider = AsyncNotifierProvider<HealthController, List<HealthScan>>(HealthController.new);

class HealthController extends AsyncNotifier<List<HealthScan>> {
  HealthRepository get _repo => ref.read(healthRepositoryProvider);
  bool _flushing = false;

  @override
  Future<List<HealthScan>> build() => _repo.load();

  List<HealthScan> get _current => state.value ?? const [];

  HealthScan? scan(String id) {
    for (final s in _current) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<void> _put(HealthScan scan) async {
    final next = [for (final s in _current) if (s.id != scan.id) s, scan];
    state = AsyncData(next);
    await _repo.save(next);
  }

  /// Saves the photos and the scan, then asks the backend. Offline: the scan
  /// is queued (state [HealthScanState.queued]) and sent later.
  Future<HealthScan> submit(HealthDraft draft) async {
    final now = ref.read(clockProvider)();
    final id = newGrowthId('health', now);
    final store = ref.read(photoStoreProvider);
    final paths = [
      for (final (i, p) in draft.photos.indexed) await store.save('${id}_$i.jpg', p.bytes),
    ];
    final scan = HealthScan(
      id: id,
      cropId: draft.cropId,
      date: now,
      photoPaths: paths,
      state: HealthScanState.queued,
      plantingId: draft.plantingId,
      regionId: draft.regionId,
      growthStage: draft.growthStage,
      weatherSummary: draft.weatherSummary,
      plantPhotoIndex: draft.plantPhotoIndex,
    );
    await _put(scan);
    return _send(scan, [for (final p in draft.photos) p.bytes], mockScenario: draft.mockScenario);
  }

  Future<HealthScan> _send(HealthScan scan, List<List<int>> images, {String? mockScenario}) async {
    try {
      final diagnosis = await ref.read(healthServiceProvider).diagnose(HealthRequest(
            images: [for (final i in images) Uint8List.fromList(i)],
            cropId: scan.cropId,
            regionId: scan.regionId,
            growthStage: scan.growthStage,
            weatherSummary: scan.weatherSummary,
            mockScenario: mockScenario,
          ));
      final done = scan.copyWith(state: HealthScanState.done, diagnosis: diagnosis);
      await _put(done);
      await _logUnmapped(done);
      return done;
    } on HealthOffline {
      await _backOff(scan.id);
      return scan;
    } on HealthFailed catch (e) {
      // The server's own words when it gave a reason (daily limit, service paused).
      final failed = scan.copyWith(state: HealthScanState.failed, failure: ApiError.from(e.cause ?? e)?.message);
      await _put(failed);
      return failed;
    }
  }

  static const _backoffKey = 'health_backoff_v1';

  Future<Map<String, dynamic>> _backoffs() async =>
      ((await ref.read(jsonStoreProvider).read(_backoffKey)) as Map?)?.cast<String, dynamic>() ?? {};

  /// Next try for a queued scan: 30 s, 1 min, 2 min ... up to 6 h.
  Future<void> _backOff(String scanId) async {
    final all = await _backoffs();
    final attempts = (((all[scanId] as Map?)?['attempts'] as int?) ?? 0) + 1;
    all[scanId] = {
      'attempts': attempts,
      'next': ref.read(clockProvider)().add(retryDelay(attempts)).toIso8601String(),
    };
    await ref.read(jsonStoreProvider).write(_backoffKey, all);
  }

  Future<void> _logUnmapped(HealthScan scan) async {
    final d = scan.diagnosis;
    if (d == null) return;
    final crops = await ref.read(cropCatalogProvider.future);
    final labels = await ref.read(diseaseLabelMapProvider.future);
    final crop = crops.byId(scan.cropId);
    final unmapped = [
      for (final i in d.issues)
        if (i.label != healthyLabel && i.label != unknownLabel && (crop == null || labels.diseaseIdFor(scan.cropId, i.label, crop: crop) == null))
          i.label,
      ...d.rejectedLabels,
    ];
    if (unmapped.isEmpty) return;
    await _repo.logUnmapped(scan.cropId, unmapped, ref.read(clockProvider)());
    try {
      await ref.read(healthServiceProvider).reportUnmapped(unmapped, scan.cropId);
    } catch (_) {
      await ref.read(outboxProvider).add('POST', healthUnmappedPath, body: {'crop': scan.cropId, 'labels': unmapped});
    }
  }

  /// Sends every queued scan that is due (all of them when [force], e.g. the
  /// "Try again now" button). Returns the scans that got a result.
  Future<List<HealthScan>> flushQueue({bool force = false}) async {
    if (_flushing) return const [];
    _flushing = true;
    final sent = <HealthScan>[];
    try {
      await future;
      final store = ref.read(photoStoreProvider);
      final backoffs = await _backoffs();
      final now = ref.read(clockProvider)();
      bool due(HealthScan s) {
        final next = DateTime.tryParse(((backoffs[s.id] as Map?)?['next'] as String?) ?? '');
        return force || next == null || !next.isAfter(now);
      }

      for (final s in [..._current.where((s) => s.state == HealthScanState.queued && due(s))]) {
        final images = [for (final p in s.photoPaths) ?await store.read(p)];
        if (images.isEmpty) continue;
        final r = await _send(s, images);
        if (r.state == HealthScanState.queued) break; // still offline
        if (r.state == HealthScanState.done) sent.add(r);
      }
      for (final s in _current.where((s) => s.feedback != null && !s.feedbackSent)) {
        await _sendFeedback(s);
      }
    } finally {
      _flushing = false;
    }
    if (sent.isNotEmpty) {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final crops = await ref.read(cropCatalogProvider.future);
      await ref.read(notificationServiceProvider).show(
            title: l10n.healthReadyTitle,
            body: l10n.healthReadyBody(sent.length, crops.byId(sent.first.cropId)?.name ?? sent.first.cropId),
          );
    }
    return sent;
  }

  Future<void> answerFollowUp(String scanId, String questionId, bool yes) async {
    final s = scan(scanId);
    if (s == null) return;
    await _put(s.copyWith(followUpAnswers: {...s.followUpAnswers, questionId: yes}));
  }

  /// Stores "Was this right?" and tries to send it. Photos go only with consent.
  Future<void> giveFeedback(String scanId, HealthFeedback feedback) async {
    final s = scan(scanId);
    if (s == null) return;
    final next = s.copyWith(feedback: feedback, feedbackSent: false);
    await _put(next);
    await _sendFeedback(next);
  }

  Future<void> _sendFeedback(HealthScan s) async {
    final f = s.feedback;
    if (f == null) return;
    final store = ref.read(photoStoreProvider);
    try {
      await ref.read(healthServiceProvider).sendFeedback({
        'scan_id': s.id,
        'crop': s.cropId,
        'region': s.regionId,
        'diagnosis': s.diagnosis?.toJson(),
        'follow_up_answers': s.followUpAnswers,
        'feedback': f.toJson(),
        if (f.keepPhotos)
          'images': [
            for (final p in s.photoPaths)
              if (await store.read(p) case final b?) base64Encode(b),
          ],
      });
      await _put(s.copyWith(feedbackSent: true));
    } catch (_) {
      // Stays unsent; flushQueue retries.
    }
  }
}


/// Sends queued scans when the phone comes online (and once at start).
/// Runs while the app is open; watched by the app widget.
final healthQueueRunnerProvider = Provider<void>((ref) {
  // Back online: try everything now. The timer only retries what is due.
  Future<void> run({bool force = false}) async {
    await ref.read(healthProvider.notifier).flushQueue(force: force);
    await ref.read(outboxProvider).drain();
  }

  ref.listen<AsyncValue<bool>>(onlineProvider, (previous, next) {
    if (next.value == true && previous?.value != true) unawaited(run(force: true));
  }, fireImmediately: true);
  // Also retry what is due (exponential back-off) every so often while the app is open.
  final every = ref.watch(retryTickProvider);
  if (every != null) {
    final timer = Timer.periodic(every, (_) => unawaited(run()));
    ref.onDispose(timer.cancel);
  }
});

/// How often queued scans and the outbox are retried while the app is open.
/// Null turns the timer off (tests).
final retryTickProvider = Provider<Duration?>((ref) => const Duration(minutes: 1));

/// The result screen's view of a scan, recomputed when follow-up answers change.
final healthAssessmentProvider = Provider.family<AsyncValue<(HealthScan, Crop, HealthAssessment)?>, String>((ref, id) {
  final scans = ref.watch(healthProvider);
  final crops = ref.watch(cropCatalogProvider);
  final labels = ref.watch(diseaseLabelMapProvider);
  final followUps = ref.watch(followUpLibraryProvider);
  for (final v in <AsyncValue<Object?>>[scans, crops, labels, followUps]) {
    if (v case AsyncError(:final error, :final stackTrace)) return AsyncError(error, stackTrace);
  }
  if (!scans.hasValue || !crops.hasValue || !labels.hasValue || !followUps.hasValue) return const AsyncLoading();
  HealthScan? scan;
  for (final s in scans.requireValue) {
    if (s.id == id) scan = s;
  }
  final crop = scan == null ? null : crops.requireValue.byId(scan.cropId);
  if (scan == null || crop == null) return const AsyncData(null);
  final d = scan.diagnosis;
  final assessment = d == null
      ? const HealthAssessment(level: HealthLevel.watch, ranked: [], questions: [], needsExpert: false, cropMatches: true)
      : assessHealth(
          diagnosis: d,
          crop: crop,
          labels: labels.requireValue,
          followUps: followUps.requireValue,
          answers: scan.followUpAnswers,
        );
  return AsyncData((scan, crop, assessment));
});

/// "Rain in the last 14 days: 12 mm. Dry spell forecast." for the request and the report.
final weatherSummaryProvider = Provider<String?>((ref) {
  final weather = ref.watch(weatherProvider).value;
  final report = ref.watch(adviceProvider).value;
  final today = dateOnly(ref.watch(clockProvider)());
  if (weather == null) return null;
  var rain = 0.0;
  for (final d in weather.forecast.daily) {
    if (!d.date.isAfter(today) && today.difference(d.date).inDays < 14) rain += d.precipitationMm ?? 0;
  }
  final temps = [for (final d in weather.forecast.daysFrom(today).take(3)) ?d.tempMaxC];
  final parts = [
    'Rain in the last 14 days: ${rain.round()} mm',
    if (temps.isNotEmpty) 'Max temperature next 3 days: ${temps.reduce((a, b) => a > b ? a : b).round()} °C',
    if (report?.advice.any((a) => a.id == 'dry_spell') ?? false) 'Dry spell forecast',
    if (report?.advice.any((a) => a.id == 'heavy_rain') ?? false) 'Heavy rain forecast',
  ];
  return parts.join('. ');
});

final shareServiceProvider = Provider<ShareService>((ref) => SharePlusService());

/// Runs the on-device photo checks; off the UI thread in the app.
typedef PhotoQualityChecker = Future<PhotoQuality> Function(Uint8List bytes);

final photoQualityCheckerProvider =
    Provider<PhotoQualityChecker>((ref) => (bytes) => Isolate.run(() => checkPhotoQuality(bytes)));
