import 'dart:math' as math;

import 'package:easy_farm/app/theme/app_theme.dart';
import 'package:easy_farm/app/theme/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG 2.x contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  double lum(Color c) {
    double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  final la = lum(a), lb = lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, theme) in [('light', buildLightTheme()), ('dark', buildDarkTheme())]) {
    group('$name theme meets WCAG AA (4.5:1 for text)', () {
      final s = theme.colorScheme;
      final x = theme.extension<EasyFarmColors>()!;
      final pairs = <String, (Color, Color)>{
        'onSurface / surface': (s.onSurface, s.surface),
        'onSurfaceVariant / surface': (s.onSurfaceVariant, s.surface),
        'onSurface / surfaceContainerLow (cards)': (s.onSurface, s.surfaceContainerLow),
        'onSurfaceVariant / surfaceContainerLow': (s.onSurfaceVariant, s.surfaceContainerLow),
        'onPrimary / primary (buttons)': (s.onPrimary, s.primary),
        'primary / surface (links, icons)': (s.primary, s.surface),
        'onPrimaryContainer / primaryContainer': (s.onPrimaryContainer, s.primaryContainer),
        'onTertiary / tertiary': (s.onTertiary, s.tertiary),
        'onTertiaryContainer / tertiaryContainer (disclaimer)': (s.onTertiaryContainer, s.tertiaryContainer),
        'onSecondaryContainer / secondaryContainer (nav)': (s.onSecondaryContainer, s.secondaryContainer),
        'onAccent / accent (gold)': (x.onAccent, x.accent),
        'onGood / good': (x.onGood, x.good),
        'onWatch / watch': (x.onWatch, x.watch),
        'onActNow / actNow': (x.onActNow, x.actNow),
      };
      for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
        test(label, () => expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: label));
      }
    });
  }

  test('brand colours are used', () {
    expect(buildLightTheme().colorScheme.primary, BrandColors.cropGreen);
    expect(buildLightTheme().colorScheme.tertiary, BrandColors.soilBrown);
  });

  test('body text is at least 16 sp', () {
    for (final t in [buildLightTheme(), buildDarkTheme()]) {
      expect(t.textTheme.bodyMedium!.fontSize, greaterThanOrEqualTo(16));
      expect(t.textTheme.bodyLarge!.fontSize, greaterThanOrEqualTo(16));
      expect(t.textTheme.bodyMedium!.fontFamily, 'NunitoSans');
    }
  });
}
