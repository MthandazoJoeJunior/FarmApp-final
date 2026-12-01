import 'dart:math';

import 'package:dio/dio.dart';

import '../storage/json_store.dart';
import 'api_client.dart';
import 'device_auth.dart';

/// Wait before retry number [attempts] (1, 2, ...): 30 s doubling up to 6 h,
/// with +/-20% jitter so many phones coming online do not retry together.
Duration retryDelay(int attempts, {Random? random}) {
  final base = 30 * pow(2, (attempts - 1).clamp(0, 20)).toDouble();
  final capped = min(base, 6 * 3600.0);
  final jitter = 0.8 + (random ?? Random()).nextDouble() * 0.4;
  return Duration(milliseconds: (capped * jitter * 1000).round());
}

/// Network errors and server overload are worth retrying; a 4xx answer is not.
bool isRetryable(Object e) {
  if (e is! DioException) return false;
  final status = e.response?.statusCode;
  if (status == null) return true; // no answer: offline, timeout, DNS
  return status == 408 || status == 429 || status >= 500;
}

class OutboxItem {
  const OutboxItem({
    required this.id,
    required this.method,
    required this.path,
    this.body,
    this.headers = const {},
    this.attempts = 0,
    this.nextAt,
  });

  factory OutboxItem.fromJson(Map<String, dynamic> j) => OutboxItem(
        id: j['id'] as String,
        method: j['method'] as String,
        path: j['path'] as String,
        body: j['body'],
        headers: ((j['headers'] as Map?) ?? const {}).cast<String, String>(),
        attempts: j['attempts'] as int? ?? 0,
        nextAt: j['next_at'] == null ? null : DateTime.parse(j['next_at'] as String),
      );

  final String id;
  final String method;
  final String path;
  final Object? body;

  /// Extra headers, e.g. the old device token for a "Delete my data" request
  /// queued after the phone's data was already wiped.
  final Map<String, String> headers;
  final int attempts;
  final DateTime? nextAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'method': method,
        'path': path,
        'body': body,
        'headers': headers,
        'attempts': attempts,
        'next_at': nextAt?.toIso8601String(),
      };
}

/// Small requests (feedback, ratings, deletions) that must reach the server
/// eventually. Saved on the phone and retried with exponential back-off.
class Outbox {
  Outbox(this.store, this.api, {DateTime Function()? clock, Random? random})
      : _clock = clock ?? DateTime.now,
        _random = random ?? Random();

  final JsonStore store;
  final ApiClient api;
  final DateTime Function() _clock;
  final Random _random;
  static const key = 'outbox_v1';
  static const maxAttempts = 12;
  bool _draining = false;

  Future<List<OutboxItem>> items() async {
    final raw = await store.read(key);
    return [if (raw is List) for (final e in raw) OutboxItem.fromJson((e as Map).cast<String, dynamic>())];
  }

  Future<void> _save(List<OutboxItem> list) => store.write(key, [for (final i in list) i.toJson()]);

  Future<void> add(String method, String path, {Object? body, Map<String, String> headers = const {}}) async {
    final id = '${_clock().microsecondsSinceEpoch.toRadixString(36)}${_random.nextInt(1 << 16)}';
    await _save([...await items(), OutboxItem(id: id, method: method, path: path, body: body, headers: headers)]);
  }

  /// Sends every item that is due. Returns how many were delivered.
  Future<int> drain() async {
    if (_draining || !api.config.live) return 0;
    _draining = true;
    var sent = 0;
    try {
      final now = _clock();
      final keep = <OutboxItem>[];
      for (final item in await items()) {
        if (item.nextAt != null && item.nextAt!.isAfter(now)) {
          keep.add(item);
          continue;
        }
        try {
          await api.dio.request<Object?>(
            item.path,
            data: item.body,
            options: Options(method: item.method, headers: item.headers),
          );
          sent++;
        } catch (e) {
          final attempts = item.attempts + 1;
          // Give up on answers that will never change (bad request) or after ~2 weeks of trying.
          if (!isRetryable(e) && ApiError.from(e)?.status != 401 || attempts >= maxAttempts) continue;
          keep.add(OutboxItem(
            id: item.id,
            method: item.method,
            path: item.path,
            body: item.body,
            headers: item.headers,
            attempts: attempts,
            nextAt: now.add(retryDelay(attempts, random: _random)),
          ));
        }
      }
      await _save(keep);
    } finally {
      _draining = false;
    }
    return sent;
  }
}
