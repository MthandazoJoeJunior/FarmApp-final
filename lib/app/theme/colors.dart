import 'package:flutter/material.dart';

/// Brand colours for Easy Farm.
abstract final class BrandColors {
  /// Deep crop green – primary.
  static const Color cropGreen = Color(0xFF2E7D32);

  /// Maize gold – accent, for highlights only (never body text on white).
  static const Color maizeGold = Color(0xFFF2B705);

  /// Warm soil brown – tertiary.
  static const Color soilBrown = Color(0xFF6D4C41);
}

/// Extra colours that [ColorScheme] does not have: the gold accent and the
/// three crop status colours used by `StatusChip`.
@immutable
class EasyFarmColors extends ThemeExtension<EasyFarmColors> {
  const EasyFarmColors({
    required this.accent,
    required this.onAccent,
    required this.good,
    required this.onGood,
    required this.watch,
    required this.onWatch,
    required this.actNow,
    required this.onActNow,
  });

  static const light = EasyFarmColors(
    accent: BrandColors.maizeGold,
    onAccent: Color(0xFF241A00),
    good: Color(0xFFC8E6C9),
    onGood: Color(0xFF0B3D0F),
    watch: Color(0xFFFFE08A),
    onWatch: Color(0xFF3D2E00),
    actNow: Color(0xFFFFDAD6),
    onActNow: Color(0xFF8C1D18),
  );

  static const dark = EasyFarmColors(
    accent: BrandColors.maizeGold,
    onAccent: Color(0xFF241A00),
    good: Color(0xFF1E4D22),
    onGood: Color(0xFFC8E6C9),
    watch: Color(0xFF4D3B00),
    onWatch: Color(0xFFFFE08A),
    actNow: Color(0xFF6E1A15),
    onActNow: Color(0xFFFFDAD6),
  );

  final Color accent;
  final Color onAccent;
  final Color good;
  final Color onGood;
  final Color watch;
  final Color onWatch;
  final Color actNow;
  final Color onActNow;

  static EasyFarmColors of(BuildContext context) =>
      Theme.of(context).extension<EasyFarmColors>() ?? light;

  @override
  EasyFarmColors copyWith({
    Color? accent,
    Color? onAccent,
    Color? good,
    Color? onGood,
    Color? watch,
    Color? onWatch,
    Color? actNow,
    Color? onActNow,
  }) =>
      EasyFarmColors(
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        good: good ?? this.good,
        onGood: onGood ?? this.onGood,
        watch: watch ?? this.watch,
        onWatch: onWatch ?? this.onWatch,
        actNow: actNow ?? this.actNow,
        onActNow: onActNow ?? this.onActNow,
      );

  @override
  EasyFarmColors lerp(ThemeExtension<EasyFarmColors>? other, double t) {
    if (other is! EasyFarmColors) return this;
    return EasyFarmColors(
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      good: Color.lerp(good, other.good, t)!,
      onGood: Color.lerp(onGood, other.onGood, t)!,
      watch: Color.lerp(watch, other.watch, t)!,
      onWatch: Color.lerp(onWatch, other.onWatch, t)!,
      actNow: Color.lerp(actNow, other.actNow, t)!,
      onActNow: Color.lerp(onActNow, other.onActNow, t)!,
    );
  }
}
