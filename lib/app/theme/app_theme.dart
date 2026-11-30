import 'package:flutter/material.dart';

import 'colors.dart';
import 'spacing.dart';
import 'text_styles.dart';

/// Light colour scheme: seeded from crop green, with primary and tertiary
/// pinned to the brand values.
final ColorScheme lightColorScheme = ColorScheme.fromSeed(
  seedColor: BrandColors.cropGreen,
  primary: BrandColors.cropGreen,
  onPrimary: Colors.white,
  tertiary: BrandColors.soilBrown,
  onTertiary: Colors.white,
);

/// Dark colour scheme: the same seed, with lighter tones so text stays readable.
final ColorScheme darkColorScheme = ColorScheme.fromSeed(
  seedColor: BrandColors.cropGreen,
  brightness: Brightness.dark,
  tertiary: const Color(0xFFE2BFB2),
  onTertiary: const Color(0xFF3E2C25),
);

ThemeData buildLightTheme() => _build(lightColorScheme, EasyFarmColors.light);

ThemeData buildDarkTheme() => _build(darkColorScheme, EasyFarmColors.dark);

ThemeData _build(ColorScheme scheme, EasyFarmColors extra) {
  final text = buildTextTheme(scheme.onSurface, scheme.onSurfaceVariant);
  const minSize = Size(Sizes.minTouchTarget, Sizes.minTouchTarget);
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Sizes.cardRadius));
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const buttonPadding = EdgeInsets.symmetric(horizontal: Spacing.xl, vertical: Spacing.md);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kFontFamily,
    textTheme: text,
    scaffoldBackgroundColor: scheme.surface,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    extensions: [extra],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: rounded,
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: minSize, textStyle: text.labelLarge),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(minimumSize: minSize, padding: buttonPadding, shape: buttonShape),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: minSize)),
    listTileTheme: ListTileThemeData(
      minVerticalPadding: Spacing.md,
      contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
      titleTextStyle: text.titleSmall,
      subtitleTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      iconColor: scheme.primary,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.secondaryContainer,
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: text.labelLarge,
      unselectedLabelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurfaceVariant,
      tabAlignment: TabAlignment.start,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.lg),
    ),
    chipTheme: ChipThemeData(
      labelStyle: text.labelLarge,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
      shape: const StadiumBorder(),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}
