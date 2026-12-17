// Draws the app icons. Run: flutter test tool/icon_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('render icons', () async {
    await save('assets/icon/app_icon.png', 1024, (canvas, size) => paintIcon(canvas, size, rounded: false));
    await save('assets/icon/app_icon_rounded.png', 1024, (canvas, size) => paintIcon(canvas, size, rounded: true));
    await save('assets/icon/tray_template.png', 44, (canvas, size) => paintGlyph(canvas, size, Colors.black));
    await save('assets/icon/tray.png', 64, (canvas, size) => paintIcon(canvas, size, rounded: true));
  });
}

Future<void> save(String path, int pixels, void Function(Canvas, Size) draw) async {
  final recorder = ui.PictureRecorder();
  final size = Size.square(pixels.toDouble());
  draw(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(pixels, pixels);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// Night sky, a band of dawn on the horizon, the crescent, and a dome with
/// the leaning minaret of Mosul.
void paintIcon(Canvas canvas, Size size, {required bool rounded}) {
  final s = size.width / 1024;
  final rect = Offset.zero & size;
  if (rounded) canvas.clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(230 * s)));
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF050A1E), Color(0xFF13245A), Color(0xFF6B4A7C), Color(0xFFF0A665)],
        stops: [0, .5, .78, 1],
      ).createShader(rect),
  );

  // stars
  final random = Random(3);
  for (var i = 0; i < 26; i++) {
    final star = Offset(random.nextDouble() * 1024, random.nextDouble() * 560) * s;
    if ((star - Offset(470, 360) * s).distance < 230 * s) continue;
    canvas.drawCircle(
      star,
      (2 + random.nextDouble() * 4) * s,
      Paint()..color = Colors.white.withValues(alpha: .3 + random.nextDouble() * .5),
    );
  }

  // crescent with glow
  final moon = Offset(470, 360) * s;
  canvas.drawCircle(
    moon,
    330 * s,
    Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFFE9B85F).withValues(alpha: .17), const Color(0x00E9B85F)],
        stops: const [.55, 1],
      ).createShader(Rect.fromCircle(center: moon, radius: 330 * s)),
  );
  canvas.drawPath(
    Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moon, radius: 190 * s)),
      Path()..addOval(Rect.fromCircle(center: moon + Offset(92, -58) * s, radius: 168 * s)),
    ),
    Paint()
      ..shader = const LinearGradient(colors: [Color(0xFFFBE3A4), Color(0xFFD9A441)])
          .createShader(Rect.fromCircle(center: moon, radius: 190 * s)),
  );
  paintGlyph(canvas, size, const Color(0xFF0A1028), skyline: true);
}

/// The skyline alone. As a tray template only its shape is used.
void paintGlyph(Canvas canvas, Size size, Color color, {bool skyline = false}) {
  final s = size.width / 1024;
  final paint = Paint()..color = color;
  final ground = 1024 * s;
  final path = Path();
  if (!skyline) {
    // tray: crescent and minaret, readable at 22 points
    final moon = Offset(420, 420) * s;
    path.addPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moon, radius: 300 * s)),
        Path()..addOval(Rect.fromCircle(center: moon + Offset(150, -90) * s, radius: 270 * s)),
      ),
      Offset.zero,
    );
  }
  // dome
  final dome = Offset(420, 0) * s;
  path
    ..addRect(Rect.fromLTRB(250 * s, ground - 170 * s, 590 * s, ground))
    ..moveTo(290 * s, ground - 170 * s)
    ..cubicTo(250 * s, ground - 300 * s, dome.dx - 40 * s, ground - 330 * s, dome.dx, ground - 400 * s)
    ..cubicTo(dome.dx + 40 * s, ground - 330 * s, 590 * s, ground - 300 * s, 550 * s, ground - 170 * s)
    ..close();
  // Al-Hadba: a tapering shaft with a slight bow, a balcony and a small cap
  path
    ..moveTo(680 * s, ground)
    ..quadraticBezierTo(690 * s, ground - 300 * s, 742 * s, ground - 560 * s)
    ..lineTo(806 * s, ground - 552 * s)
    ..quadraticBezierTo(792 * s, ground - 280 * s, 800 * s, ground)
    ..close()
    ..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(722 * s, ground - 600 * s, 834 * s, ground - 556 * s), Radius.circular(8 * s)))
    ..moveTo(748 * s, ground - 600 * s)
    ..lineTo(756 * s, ground - 660 * s)
    ..lineTo(804 * s, ground - 660 * s)
    ..lineTo(812 * s, ground - 600 * s)
    ..close()
    ..addOval(Rect.fromCircle(center: Offset(780 * s, ground - 690 * s), radius: 32 * s));
  if (skyline) path.addRect(Rect.fromLTRB(0, ground - 60 * s, 1024 * s, ground));
  canvas.drawPath(path, paint);
}
