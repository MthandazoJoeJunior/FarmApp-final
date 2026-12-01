/// On-device photo checks before a Health check photo is sent: too blurry,
/// too dark, or the plant is too small in the picture. Pure Dart.
library;

import 'dart:typed_data';

import 'package:image/image.dart' as img;

enum PhotoProblem { blurry, dark, tooSmall }

/// Limits are starting values; tune them on real phones in the field.
class PhotoQualityLimits {
  const PhotoQualityLimits({this.minSharpness = 40, this.minBrightness = 50, this.minPlantShare = 0.12, this.side = 256});

  /// Variance of the Laplacian on a [side]-px grey copy; lower = blurrier.
  final double minSharpness;

  /// Mean brightness 0–255.
  final double minBrightness;

  /// Share of pixels that look like plant (green or yellow).
  final double minPlantShare;
  final int side;
}

class PhotoQuality {
  const PhotoQuality({required this.sharpness, required this.brightness, required this.plantShare, required this.problems});

  final double sharpness;
  final double brightness;
  final double plantShare;
  final List<PhotoProblem> problems;

  bool get ok => problems.isEmpty;
}

/// Share of pixels that look like a leaf: excess green 2G - R - B above a
/// small margin (green and yellow leaves; not soil, sky or skin).
double plantShareOf(img.Image image) {
  var plant = 0;
  for (final p in image) {
    if (2 * p.g - p.r - p.b > 20) plant++;
  }
  return plant / (image.width * image.height);
}

PhotoQuality checkPhotoQuality(Uint8List bytes, {PhotoQualityLimits limits = const PhotoQualityLimits()}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    return const PhotoQuality(sharpness: 0, brightness: 0, plantShare: 0, problems: [PhotoProblem.blurry]);
  }
  final small = decoded.width >= decoded.height
      ? img.copyResize(decoded, width: limits.side, interpolation: img.Interpolation.average)
      : img.copyResize(decoded, height: limits.side, interpolation: img.Interpolation.average);
  final w = small.width;
  final h = small.height;
  final grey = Float64List(w * h);
  var sum = 0.0;
  for (final p in small) {
    final l = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
    grey[p.y * w + p.x] = l.toDouble();
    sum += l;
  }
  final brightness = sum / (w * h);

  // Variance of the 4-neighbour Laplacian.
  var n = 0;
  var mean = 0.0;
  var m2 = 0.0;
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final lap = grey[i - 1] + grey[i + 1] + grey[i - w] + grey[i + w] - 4 * grey[i];
      n++;
      final d = lap - mean;
      mean += d / n;
      m2 += d * (lap - mean);
    }
  }
  final sharpness = n < 2 ? 0.0 : m2 / (n - 1);
  final plantShare = plantShareOf(small);

  return PhotoQuality(
    sharpness: sharpness,
    brightness: brightness,
    plantShare: plantShare,
    problems: [
      if (brightness < limits.minBrightness) PhotoProblem.dark,
      if (sharpness < limits.minSharpness) PhotoProblem.blurry,
      if (plantShare < limits.minPlantShare) PhotoProblem.tooSmall,
    ],
  );
}
