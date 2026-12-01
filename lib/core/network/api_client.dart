import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'device_auth.dart';

/// HTTP client for the Easy Farm backend proxy.
///
/// Short timeouts and a small retry budget suit weak, costly mobile data.
/// With [AppConfig.useMocks] on, requests are answered from [MockResponses]
/// and never leave the phone.
class ApiClient {
  ApiClient(this.config, {Dio? dio, MockResponses? mocks, DeviceAuth? deviceAuth})
      : dio = dio ?? Dio() {
    this.dio.options = BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      responseType: ResponseType.json,
    );
    if (config.useMocks) {
      this.dio.interceptors.add(MockInterceptor(mocks ?? MockResponses()));
    } else {
      if (deviceAuth != null) this.dio.interceptors.add(DeviceTokenInterceptor(this.dio, deviceAuth));
      this.dio.interceptors.add(RetryInterceptor(this.dio));
    }
  }

  final AppConfig config;
  final Dio dio;

  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? query}) {
    _checkConfigured();
    return dio.get<T>(path, queryParameters: query);
  }

  /// [timeout] overrides the send/receive timeouts (vision calls use 20 s).
  Future<Response<T>> post<T>(String path, {Object? data, Duration? timeout}) {
    _checkConfigured();
    return dio.post<T>(
      path,
      data: data,
      options: timeout == null ? null : Options(sendTimeout: timeout, receiveTimeout: timeout),
    );
  }

  Future<Response<T>> delete<T>(String path) {
    _checkConfigured();
    return dio.delete<T>(path);
  }

  /// POST that returns the raw byte stream (Server-Sent Events). No retry:
  /// a half-sent stream must not be replayed.
  Future<Response<ResponseBody>> postStream(String path, {Object? data}) {
    _checkConfigured();
    return dio.post<ResponseBody>(
      path,
      data: data,
      // Streamed reply: allow up to a minute between pieces of text.
      options: Options(
        responseType: ResponseType.stream,
        headers: {'Accept': 'text/event-stream'},
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
  }

  void _checkConfigured() {
    if (!config.useMocks && !config.hasApiBaseUrl) {
      throw StateError('API_BASE_URL is not set. Pass --dart-define=API_BASE_URL=... or keep USE_MOCKS=true.');
    }
  }
}

/// Retries idempotent requests (GET/HEAD) on timeouts and connection errors.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(this.dio, {this.maxRetries = 2, this.baseDelay = const Duration(milliseconds: 800)});

  final Dio dio;
  final int maxRetries;
  final Duration baseDelay;

  static const _attemptKey = 'easy_farm_retry_attempt';

  static bool shouldRetry(DioException e) {
    const retryable = {
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.connectionError,
    };
    final method = e.requestOptions.method.toUpperCase();
    return retryable.contains(e.type) && (method == 'GET' || method == 'HEAD');
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final attempt = (err.requestOptions.extra[_attemptKey] as int?) ?? 0;
    if (!shouldRetry(err) || attempt >= maxRetries) {
      return handler.next(err);
    }
    await Future<void>.delayed(baseDelay * (attempt + 1));
    final options = err.requestOptions..extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

/// Canned responses used while the backend proxy does not exist yet.
class MockResponses {
  final Map<String, Object? Function(RequestOptions)> _handlers = {};

  /// Registers a mock for `METHOD path`, e.g. `register('GET', '/weather', ...)`.
  void register(String method, String path, Object? Function(RequestOptions request) handler) {
    _handlers['${method.toUpperCase()} $path'] = handler;
  }

  Object? Function(RequestOptions)? lookup(RequestOptions o) =>
      _handlers['${o.method.toUpperCase()} ${o.path}'];
}

class MockInterceptor extends Interceptor {
  MockInterceptor(this.mocks);

  final MockResponses mocks;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final mock = mocks.lookup(options);
    if (mock == null) {
      handler.reject(DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: 'No mock registered for ${options.method} ${options.path}',
      ));
      return;
    }
    handler.resolve(Response<dynamic>(requestOptions: options, statusCode: 200, data: mock(options)));
  }
}
