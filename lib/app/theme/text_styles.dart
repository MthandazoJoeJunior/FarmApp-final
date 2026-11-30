import 'package:flutter/material.dart';

/// Text styles used across Easy Farm. Sizes match the original screens.
abstract final class AppTextStyles {
  /// App-bar titles (22, bold).
  static const TextStyle appBarTitle = TextStyle(fontSize: 22, fontWeight: FontWeight.bold);

  /// Expansion tile headings in crop guides (18).
  static const TextStyle tileTitle = TextStyle(fontSize: 18, fontWeight: FontWeight.normal);

  /// FAQ question headings (17).
  static const TextStyle faqQuestion = TextStyle(fontSize: 17, fontWeight: FontWeight.normal);

  /// Body text inside guide tiles (15).
  static const TextStyle body = TextStyle(fontSize: 15);

  /// Picker text on the region screen (17).
  static const TextStyle picker = TextStyle(fontSize: 17);

  /// Section heading with underline (20, bold).
  static const TextStyle sectionHeading = TextStyle(fontSize: 20, fontWeight: FontWeight.bold);

  /// Small print such as source references (12).
  static const TextStyle caption = TextStyle(fontSize: 12, color: Colors.black54);
}
