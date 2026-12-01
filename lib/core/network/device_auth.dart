import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../storage/json_store.dart';

/// Signed device token from the Easy Farm backend (`POST /v1/device/register`).
/// Sent as `X-Device-Token` on every API call; it ties daily limits and
/// "Delete my data" to this install. No name, phone or account is involved.
class DeviceAuth {
  DeviceAuth(this.store, {Random? random}) : _random = random ?? Random.secure();

  final JsonStore store;
  final Random _random;
  static const installKey = 'install_id_v1';
  static const tokenKey = 'device_token_v1';

  Future<String> installId() async {
    final existing = await store.read(installKey);
    if (existing is String) return existing;
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final id = List.generate(32, (_) => chars[_random.nextInt(chars.length)]).join();
    await store.write(installKey, id);
    return id;
  }

  Future<String?> token() async => await store.read(tokenKey) as String?;

  Future<void> saveToken(String token) => store.write(tokenKey, token);

  Future<void> clear() async {
    await store.delete(tokenKey);
    await store.delete(installKey);
  }
}

/// Adds the device token, registering first when needed, and re-registers once
/// when the server says the token is no longer valid.
class DeviceTokenInterceptor extends QueuedInterceptor {
  DeviceTokenInterceptor(this.dio, this.auth);

  final Dio dio;
  final DeviceAuth auth;
  static const registerPath = '/v1/device/register';
  static const _retried = 'easy_farm_device_retried';

  static bool _open(String path) => path == registerPath || path.startsWith('/v1/content');

  /// A separate client for registration: going through [dio] would wait on
  /// this queued interceptor and never finish.
  late final Dio _plain = Dio(BaseOptions(
    baseUrl: dio.options.baseUrl,
    connectTimeout: dio.options.connectTimeout,
    receiveTimeout: dio.options.receiveTimeout,
    responseType: ResponseType.json,
  ));

  /// Tests give the registration client a fake adapter.
  @visibleForTesting
  Dio get plainForTests => _plain;

  Future<String> _register() async {
    final res = await _plain.post<Map<String, dynamic>>(registerPath, data: {'install_id': await auth.installId()});
    final token = res.data!['token'] as String;
    await auth.saveToken(token);
    return token;
  }

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Open endpoints, or a request that already carries a token (a queued deletion).
    if (_open(options.path) || options.headers.containsKey('X-Device-Token')) return handler.next(options);
    try {
      final token = await auth.token() ?? await _register();
      options.headers['X-Device-Token'] = token;
      handler.next(options);
    } on DioException catch (e) {
      handler.reject(e);
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final o = err.requestOptions;
    if (err.response?.statusCode != 401 || _open(o.path) || o.extra[_retried] == true) return handler.next(err);
    try {
      await auth.store.delete(DeviceAuth.tokenKey);
      o.headers['X-Device-Token'] = await _register();
      o.extra[_retried] = true;
      handler.resolve(await dio.fetch<dynamic>(o));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

/// The backend's error body: `{"error": {"code": "quota", "message": "..."}}`.
class ApiError implements Exception {
  const ApiError({required this.status, required this.code, required this.message});

  /// Null when the response is not an Easy Farm error.
  static ApiError? from(Object e) {
    if (e is! DioException) return null;
    final data = e.response?.data;
    final err = data is Map ? data['error'] : null;
    if (err is! Map) return null;
    return ApiError(status: e.response!.statusCode ?? 0, code: '${err['code']}', message: '${err['message']}');
  }

  final int status;

  /// e.g. `quota` (daily limit), `spend_cap` (paused this month), `refused`, `upstream`.
  final String code;

  /// Plain-English text written by the server for the farmer.
  final String message;

  @override
  String toString() => 'ApiError($status $code): $message';
}
