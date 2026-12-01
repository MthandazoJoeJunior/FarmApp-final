/// Plant height from a photo with a reference object. Pure Dart.
library;

import 'growth_models.dart';

/// height_cm = (plant_pixel_length / reference_pixel_length) x reference_cm.
///
/// Returns null when the reference is too short to measure (fewer than
/// [minReferencePixels] pixels) or [referenceCm] is not positive: never show a
/// height without a usable reference.
double? heightFromPixels({
  required double plantPixels,
  required double referencePixels,
  required double referenceCm,
  double minReferencePixels = 10,
}) {
  if (referencePixels < minReferencePixels || referenceCm <= 0 || plantPixels < 0) return null;
  return plantPixels / referencePixels * referenceCm;
}

/// Height from the four handles.
double? heightFromHandles(Handles h, double referenceCm) =>
    heightFromPixels(plantPixels: h.plantPixels, referencePixels: h.referencePixels, referenceCm: referenceCm);

/// A height with its uncertainty band (default +/-10%).
class HeightEstimate {
  const HeightEstimate(this.cm, {this.uncertaintyPct = 10});

  final double cm;
  final double uncertaintyPct;

  double get low => cm * (1 - uncertaintyPct / 100);
  double get high => cm * (1 + uncertaintyPct / 100);
}

/// Plants per hectare from a count over [rowLengthM] of one row and the row spacing.
double? plantsPerHa({required num count, required num rowSpacingCm, num rowLengthM = 10}) {
  if (rowSpacingCm <= 0 || rowLengthM <= 0 || count < 0) return null;
  final areaM2 = rowLengthM * rowSpacingCm / 100;
  return count / areaM2 * 10000;
}
