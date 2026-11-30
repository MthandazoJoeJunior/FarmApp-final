import 'package:flutter/material.dart';

/// Bundled font (assets/fonts, SIL Open Font License). Never downloaded at runtime.
const String kFontFamily = 'NunitoSans';

/// Type scale. Body text is at least 16 sp; only captions (source notes) are smaller.
TextTheme buildTextTheme(Color onSurface, Color onSurfaceVariant) {
  TextStyle s(double size, FontWeight w, {double height = 1.35, Color? color}) =>
      TextStyle(fontFamily: kFontFamily, fontSize: size, fontWeight: w, height: height, color: color ?? onSurface);

  return TextTheme(
    displaySmall: s(32, FontWeight.w800, height: 1.2),
    headlineMedium: s(28, FontWeight.w800, height: 1.2),
    headlineSmall: s(24, FontWeight.w700, height: 1.25),
    titleLarge: s(22, FontWeight.w700, height: 1.25),
    titleMedium: s(18, FontWeight.w700),
    titleSmall: s(16, FontWeight.w700),
    bodyLarge: s(18, FontWeight.w400, height: 1.45),
    bodyMedium: s(16, FontWeight.w400, height: 1.45),
    bodySmall: s(14, FontWeight.w400, color: onSurfaceVariant),
    labelLarge: s(16, FontWeight.w700),
    labelMedium: s(14, FontWeight.w600),
    labelSmall: s(13, FontWeight.w600),
  );
}
