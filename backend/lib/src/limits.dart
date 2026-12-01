import 'dart:convert';

import 'package:http/http.dart' as http;

import 'log.dart';
import 'store.dart';

String _day(DateTime t) => t.toUtc().toIso8601String().substring(0, 10);
String _month(DateTime t) => t.toUtc().toIso8601String().substring(0, 7);

enum Quota { scans, chat, weather }

/// Per-device daily limits (e.g. 20 scans and 100 chat messages a day).
class RateLimiter {
  RateLimiter(this.store, this.limits, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Store store;
  final Map<Quota, int> limits;
  final DateTime Function() _clock;

  String _key(String deviceId, Quota q) => 'limits/${_day(_clock())}/$deviceId/${q.name}';

  /// Counts one use. False when the device is over today's limit.
  Future<bool> take(String deviceId, Quota q) async {
    final key = _key(deviceId, q);
    final used = (await store.read(key) as int?) ?? 0;
    if (used >= (limits[q] ?? 0)) return false;
    await store.write(key, used + 1);
    return true;
  }

  Future<int> used(String deviceId, Quota q) async => (await store.read(_key(deviceId, q)) as int?) ?? 0;
}

/// Estimated monthly spend on paid AI and disease APIs, with a hard cap and
/// alerts at 80% and 100%. Estimates come from token usage x configured prices.
class SpendTracker {
  SpendTracker(this.store, {required this.capUsd, this.webhook, Log? log, http.Client? client, DateTime Function()? clock})
      : _log = log ?? Log(),
        _http = client ?? http.Client(),
        _clock = clock ?? DateTime.now;

  final Store store;
  final double capUsd;
  final String? webhook;
  final Log _log;
  final http.Client _http;
  final DateTime Function() _clock;

  String get _key => 'spend/${_month(_clock())}';

  Future<double> spent() async => ((await store.read(_key) as Map?)?['usd'] as num?)?.toDouble() ?? 0;

  /// False when this month's cap is reached: paid calls then return 503.
  Future<bool> allowed() async => await spent() < capUsd;

  Future<void> add(double usd, String what) async {
    if (usd <= 0) return;
    final m = (await store.read(_key) as Map?)?.cast<String, Object?>() ?? {'usd': 0.0, 'alerts': <String>[]};
    final before = (m['usd'] as num).toDouble();
    final after = before + usd;
    final alerts = [...((m['alerts'] as List?) ?? const []).cast<String>()];
    m['usd'] = after;
    for (final (level, frac) in [('80', 0.8), ('100', 1.0)]) {
      if (after >= capUsd * frac && !alerts.contains(level)) {
        alerts.add(level);
        await _alert('Easy Farm AI spend reached $level% of the monthly cap '
            '(\$${after.toStringAsFixed(2)} of \$${capUsd.toStringAsFixed(2)}).');
      }
    }
    m['alerts'] = alerts;
    await store.write(_key, m);
    _log.info('spend', {'what': what, 'usd': double.parse(usd.toStringAsFixed(6)), 'month_usd': double.parse(after.toStringAsFixed(4))});
  }

  Future<void> _alert(String message) async {
    _log.warn('spend_alert', {'message': message});
    final url = webhook;
    if (url == null) return;
    try {
      await _http.post(Uri.parse(url), headers: {'content-type': 'application/json'}, body: jsonEncode({'text': message}));
    } catch (e) {
      _log.error('spend_alert_failed', {'error': '$e'});
    }
  }
}
