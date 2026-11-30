// Generates the launcher icon and splash PNGs in assets/branding/ from the
// same LeafPainter the app uses. Run when the mark changes:
//
//   flutter test tool/generate_brand_assets_test.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_farm/app/theme/colors.dart';
import 'package:easy_farm/core/widgets/brand_mark.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _write(String path, int w, int h, void Function(Canvas canvas, Size size) draw) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  draw(canvas, Size(w.toDouble(), h.toDouble()));
  final image = await recorder.endRecording().toImage(w, h);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('generate brand assets', (tester) async {
    await tester.runAsync(() async {
      final loader = FontLoader('NunitoSans')
        ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/NunitoSans-800.ttf').readAsBytesSync())));
      await loader.load();

      // Full icon (iOS, legacy Android): green square, white leaf. No text.
      await _write('assets/branding/icon.png', 1024, 1024,
          (c, s) => const LeafPainter(rounded: false).paint(c, s));

      // Adaptive icon foreground: leaf only, inside the 66% safe zone.
      await _write('assets/branding/icon_foreground.png', 1024, 1024,
          (c, s) => const LeafPainter(background: null, leafScale: 0.40).paint(c, s));

      // Splash image (pre-Android 12 and iOS): leaf on transparent.
      await _write('assets/branding/splash.png', 768, 768,
          (c, s) => const LeafPainter(background: null, leafScale: 0.62).paint(c, s));

      // Android 12+ splash icon: must fit inside the circular mask.
      await _write('assets/branding/splash_android12.png', 960, 960,
          (c, s) => const LeafPainter(background: null, leafScale: 0.45).paint(c, s));

      // Splash branding: the name "Easy Farm" in white.
      await _write('assets/branding/splash_branding.png', 800, 200, (c, s) {
        final pb = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: TextAlign.center))
          ..pushStyle(ui.TextStyle(
            color: const Color(0xFFFFFFFF),
            fontFamily: 'NunitoSans',
            fontSize: 110,
            fontWeight: FontWeight.w800,
          ))
          ..addText('Easy Farm');
        final p = pb.build()..layout(ui.ParagraphConstraints(width: s.width));
        c.drawParagraph(p, Offset(0, (s.height - p.height) / 2));
      });
    });
    expect(File('assets/branding/icon.png').existsSync(), isTrue);
    expect(BrandColors.cropGreen, const Color(0xFF2E7D32));
  });
}
