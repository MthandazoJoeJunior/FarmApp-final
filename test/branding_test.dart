// Release check: "Easy Farm" everywhere a farmer sees the name, and no old
// name left in anything that ships.
import 'dart:convert';
import 'dart:io';

import 'package:easy_farm/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Whole words only ("preplant application" in a crop guide is fine).
final oldNames = RegExp(r'\bplant[_ ]?app\b|com\.example\.plant', caseSensitive: false);

Iterable<File> shipped() sync* {
  for (final dir in ['lib', 'assets', 'android/app/src', 'ios/Runner']) {
    for (final e in Directory(dir).listSync(recursive: true)) {
      if (e is File && RegExp(r'\.(dart|json|xml|plist|md|arb|gradle|kts|storyboard|txt)$').hasMatch(e.path)) yield e;
    }
  }
  yield File('pubspec.yaml');
  yield File('android/app/build.gradle.kts');
}

void main() {
  setUp(useInMemoryPrefs);

  test('launcher label (Android) and display name (iOS) are "Easy Farm"', () {
    expect(File('android/app/src/main/AndroidManifest.xml').readAsStringSync(), contains('android:label="Easy Farm"'));
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<key>CFBundleDisplayName</key>\n\t\t<string>Easy Farm</string>'.replaceAll('\n', plist.contains('\r\n') ? '\r\n' : '\n')));
  });

  test('app title, About and share text say Easy Farm', () {
    final arb = jsonDecode(File('lib/core/l10n/arb/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    expect(arb['appTitle'], 'Easy Farm');
    expect(arb['aboutTitle'], contains('Easy Farm'));
    expect(arb['shareText'], contains('Easy Farm'));
  });

  test('no old app name in anything that ships', () {
    for (final f in shipped().where((f) => f.existsSync())) {
      expect(oldNames.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('splash and icon assets exist (generated from tool/generate_brand_assets_test.dart)', () {
    for (final p in ['assets/branding/icon.png', 'assets/branding/splash.png', 'assets/branding/splash_branding.png']) {
      expect(File(p).existsSync(), isTrue, reason: p);
    }
  });

  testWidgets('Home shows Easy Farm in the app bar', (tester) async {
    await pumpEasyFarm(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Easy Farm'), findsOneWidget);
  });
}
