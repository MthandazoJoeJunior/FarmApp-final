import 'package:flutter/widgets.dart';

/// Spacing scale: 4 / 8 / 12 / 16 / 24 / 32.
abstract final class Spacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Side padding for screen content.
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: lg, vertical: lg);
}

/// Shape and size rules.
abstract final class Sizes {
  static const double cardRadius = 16;
  static const double minTouchTarget = 48;
}
