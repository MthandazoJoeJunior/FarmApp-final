import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/growth_models.dart';

/// Endpoint on the Easy Farm backend (built in Prompt 8; mocked until then).
const growthVisionPath = '/v1/vision/growth';

/// What the backend vision model found. Coordinates are pixels of the uploaded image.
class VisionResult {
  const VisionResult({
    required this.referenceFound,
    this.referenceBox,
    this.plantBase,
    this.plantTop,
    this.leafCountEstimate,
    this.confidence = 0,
  });

  factory VisionResult.fromJson(Map<String, dynamic> j) {
    PixelPoint? pt(Object? v) => v is List && v.length == 2 ? PixelPoint.fromJson(v) : null;
    final box = j['reference_box'];
    return VisionResult(
      referenceFound: j['reference_found'] as bool? ?? false,
      referenceBox: box is List && box.length == 4 ? [for (final v in box) (v as num).toDouble()] : null,
      plantBase: pt(j['plant_base_xy']),
      plantTop: pt(j['plant_top_xy']),
      leafCountEstimate: (j['leaf_count_estimate'] as num?)?.round(),
      confidence: (j['confidence'] as num?)?.toDouble() ?? 0,
    );
  }

  final bool referenceFound;

  /// [x0, y0, x1, y1] around the upright reference.
  final List<double>? referenceBox;
  final PixelPoint? plantBase;
  final PixelPoint? plantTop;
  final int? leafCountEstimate;
  final double confidence;

  /// Handle positions to start from, or null when anything is missing.
  /// The farmer always confirms or moves them.
  Handles? get handles {
    final b = referenceBox;
    if (!referenceFound || b == null || plantBase == null || plantTop == null) return null;
    final cx = (b[0] + b[2]) / 2;
    return Handles(
      refBottom: PixelPoint(cx, b[3]),
      refTop: PixelPoint(cx, b[1]),
      plantBase: plantBase!,
      plantTop: plantTop!,
    );
  }
}

abstract class GrowthVisionService {
  /// Throws on network failure; the screen then falls back to manual handles.
  Future<VisionResult> analyse({
    required Uint8List jpeg,
    required int width,
    required int height,
    required String cropId,
    required ReferenceKind reference,
  });
}

/// Sends the (already GPS-free) photo to the Easy Farm backend proxy.
class ApiGrowthVisionService implements GrowthVisionService {
  ApiGrowthVisionService(this.api);

  final ApiClient api;

  @override
  Future<VisionResult> analyse({
    required Uint8List jpeg,
    required int width,
    required int height,
    required String cropId,
    required ReferenceKind reference,
  }) async {
    final res = await api.post<Object?>(growthVisionPath, timeout: const Duration(seconds: 20), data: {
      'image_jpeg_base64': base64Encode(jpeg),
      'width': width,
      'height': height,
      'crop': cropId,
      'reference': reference.name,
    });
    final data = res.data;
    if (data is! Map) throw const FormatException('Unexpected vision response');
    return VisionResult.fromJson(data.cast<String, dynamic>());
  }
}

/// Mock for `POST /v1/vision/growth` until the backend exists: suggests the
/// default handle layout with low confidence, so the farmer must check it.
Object? mockGrowthVision(RequestOptions request) {
  final body = request.data is Map ? (request.data as Map).cast<String, dynamic>() : const <String, dynamic>{};
  final w = (body['width'] as num?)?.toDouble() ?? 1000;
  final h = (body['height'] as num?)?.toDouble() ?? 1000;
  final d = Handles.defaults(w, h);
  return {
    'reference_found': true,
    'reference_box': [w * 0.27, d.refTop.y, w * 0.33, d.refBottom.y],
    'plant_base_xy': d.plantBase.toJson(),
    'plant_top_xy': d.plantTop.toJson(),
    'leaf_count_estimate': null,
    'confidence': 0.2,
    'mock': true,
  };
}
