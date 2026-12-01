import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/health_models.dart';

/// Endpoints on the Easy Farm backend (Prompt 8 builds them; mocked until then).
const healthVisionPath = '/v1/vision/health';
const healthFeedbackPath = '/v1/health/feedback';
const healthUnmappedPath = '/v1/health/unmapped-labels';

/// What the app sends for a Health check. No keys or secrets: the backend
/// holds the disease-provider and vision-model keys.
class HealthRequest {
  const HealthRequest({
    required this.images,
    required this.cropId,
    this.regionId,
    this.growthStage,
    this.weatherSummary,
    this.keepPhotos = false,
    this.mockScenario,
  });

  /// Prepared JPEGs (max 1280 px, EXIF/GPS removed). First = worst leaf close-up.
  final List<Uint8List> images;
  final String cropId;
  final String? regionId;
  final String? growthStage;
  final String? weatherSummary;

  /// The farmer agreed the server may keep the photos. Default: not kept.
  final bool keepPhotos;

  /// Mock backend only: pick a canned scenario (tests and demos).
  final String? mockScenario;

  Map<String, dynamic> toJson() => {
        'images': [for (final i in images) base64Encode(i)],
        'crop': cropId,
        'region': regionId,
        'growth_stage': growthStage,
        'weather_summary': weatherSummary,
        'keep_photos': keepPhotos,
        'mock_scenario': ?mockScenario,
      };
}

/// No connection: the scan is queued and sent later.
class HealthOffline implements Exception {
  const HealthOffline([this.cause]);
  final Object? cause;
}

/// The backend answered but the answer could not be used.
class HealthFailed implements Exception {
  const HealthFailed([this.cause]);
  final Object? cause;
}

abstract class HealthService {
  Future<HealthDiagnosis> diagnose(HealthRequest request);
  Future<void> sendFeedback(Map<String, dynamic> feedback);
  Future<void> reportUnmapped(List<String> labels, String cropId);
}

bool _offline(Object e) =>
    e is SocketException ||
    (e is DioException &&
        (e.error is SocketException ||
            const {
              DioExceptionType.connectionError,
              DioExceptionType.connectionTimeout,
              DioExceptionType.sendTimeout,
              DioExceptionType.receiveTimeout,
            }.contains(e.type)));

class ApiHealthService implements HealthService {
  ApiHealthService(this.api);

  final ApiClient api;

  /// Vision calls get 20 s; small posts use the client default.
  Future<Object?> _post(String path, Object body, {Duration? timeout}) async {
    try {
      return (await api.post<Object?>(path, data: body, timeout: timeout)).data;
    } catch (e) {
      if (_offline(e)) throw HealthOffline(e);
      throw HealthFailed(e);
    }
  }

  @override
  Future<HealthDiagnosis> diagnose(HealthRequest request) async {
    final data = await _post(healthVisionPath, request.toJson(), timeout: const Duration(seconds: 20));
    if (data is! Map) throw const HealthFailed('Unexpected response');
    try {
      return HealthDiagnosis.fromJson(data.cast<String, dynamic>());
    } catch (e) {
      throw HealthFailed(e);
    }
  }

  @override
  Future<void> sendFeedback(Map<String, dynamic> feedback) => _post(healthFeedbackPath, feedback);

  @override
  Future<void> reportUnmapped(List<String> labels, String cropId) =>
      _post(healthUnmappedPath, {'crop': cropId, 'labels': labels});
}
