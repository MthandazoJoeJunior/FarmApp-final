import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Signed device tokens: the app registers once with a random install id and
/// gets back `<deviceId>.<expiry>.<hmac>`; every API call sends it in
/// `X-Device-Token`. It ties rate limits and data deletion to one install.
///
/// This is the "signed device tokens" option. It stops casual abuse, not a
/// determined attacker; add Play Integrity verification at registration before
/// a large launch (docs/BACKEND.md -> Device check).
class DeviceTokens {
  DeviceTokens(this.secret, {DateTime Function()? clock, this.lifetime = const Duration(days: 180)})
      : _clock = clock ?? DateTime.now;

  final String secret;
  final Duration lifetime;
  final DateTime Function() _clock;

  static final _idPattern = RegExp(r'^[A-Za-z0-9_-]{16,64}$');

  String _sign(String payload) =>
      base64Url.encode(Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(payload)).bytes).replaceAll('=', '');

  /// The server picks the device id; the app's install id only seeds it, so
  /// two installs can't share counters by sending the same id.
  ({String deviceId, String token, DateTime expires}) issue(String installId) {
    if (!_idPattern.hasMatch(installId)) throw const FormatException('install_id must be 16-64 letters, digits, - or _');
    final rand = Random.secure();
    final salt = List.generate(8, (_) => rand.nextInt(256));
    final deviceId = 'd${base64Url.encode(sha256.convert([...utf8.encode(installId), ...salt]).bytes).substring(0, 22)}'
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), 'x');
    final expires = _clock().toUtc().add(lifetime);
    final payload = '$deviceId.${expires.millisecondsSinceEpoch ~/ 1000}';
    return (deviceId: deviceId, token: '$payload.${_sign(payload)}', expires: expires);
  }

  /// The device id, or null when the token is missing, forged or expired.
  String? verify(String? token) {
    if (token == null) return null;
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final payload = '${parts[0]}.${parts[1]}';
    final expected = _sign(payload);
    // Constant-time compare.
    if (expected.length != parts[2].length) return null;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected.codeUnitAt(i) ^ parts[2].codeUnitAt(i);
    }
    if (diff != 0) return null;
    final exp = int.tryParse(parts[1]);
    if (exp == null || _clock().toUtc().millisecondsSinceEpoch ~/ 1000 > exp) return null;
    return parts[0];
  }
}
