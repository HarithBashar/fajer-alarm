import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The page background: a quiet sky, stars at night, and a faint eight-point
/// star lattice that fades out downwards.
class SkyBackground extends StatefulWidget {
  const SkyBackground({super.key, required this.child});

  final Widget child;

  @override
  State<SkyBackground> createState() => _SkyBackgroundState();
}

class _SkyBackgroundState extends State<SkyBackground> with SingleTickerProviderStateMixin {
  late final AnimationController twinkle;

  @override
  void initState() {
    super.initState();
    twinkle = AnimationController(vsync: this, duration: const Duration(seconds: 12));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = AppColors.of(context).isDark && !MediaQuery.disableAnimationsOf(context);
    if (animate && !twinkle.isAnimating) twinkle.repeat();
    if (!animate) twinkle.stop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors.sky),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // lattice
          RepaintBoundary(child: CustomPaint(painter: LatticePainter(colors.gold.withValues(alpha: .10)))),

          // stars
          if (colors.isDark) RepaintBoundary(child: CustomPaint(painter: StarsPainter(twinkle))),

          // content
          RepaintBoundary(child: widget.child),
        ],
      ),
    );
  }

  @override
  void dispose() {
    twinkle.dispose();
    super.dispose();
  }
}

class StarsPainter extends CustomPainter {
  StarsPainter(this.twinkle, {this.count = 46, this.fade = .62}) : super(repaint: twinkle);

  final Animation<double> twinkle;
  final int count;

  /// How far down the stars reach, as a share of the height.
  final double fade;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(11);
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final x = random.nextDouble() * size.width;
      final depth = random.nextDouble();
      final radius = .5 + random.nextDouble() * 1.1;
      final phase = random.nextDouble();
      final speed = 1 + random.nextInt(3);
      final glow = .5 + .5 * sin(2 * pi * (twinkle.value * speed + phase));
      paint.color = Colors.white.withValues(alpha: (.15 + .6 * glow) * (1 - depth));
      canvas.drawCircle(Offset(x, depth * size.height * fade), radius, paint);
    }
  }

  @override
  bool shouldRepaint(StarsPainter oldDelegate) => false;
}

class LatticePainter extends CustomPainter {
  LatticePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 92.0;
    final height = min(size.height * .55, 460.0);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, height));
    final path = Path();
    for (var y = 0.0; y < height + cell; y += cell) {
      for (var x = 0.0; x < size.width + cell; x += cell) {
        addEightPointStar(path, Offset(x, y), cell * .5);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(LatticePainter oldDelegate) => oldDelegate.color != color;
}

/// Two squares, one turned by 45 degrees: the khatam of Islamic tilework.
void addEightPointStar(Path path, Offset center, double radius) {
  for (final turn in [0.0, pi / 4]) {
    for (var i = 0; i < 4; i++) {
      final angle = turn + i * pi / 2;
      final point = center + Offset(cos(angle), sin(angle)) * radius;
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    path.close();
  }
}

/// The skyline card: today's sky over Mosul, with the sun or the moon where it
/// stands right now and the leaning Al-Hadba minaret.
class SkylinePainter extends CustomPainter {
  SkylinePainter({
    required this.minutes,
    required this.sunrise,
    required this.sunset,
    required this.entry,
    required this.twinkle,
  }) : super(repaint: Listenable.merge([entry, twinkle]));

  final int minutes;
  final int sunrise;
  final int sunset;
  final Animation<double> entry;
  final Animation<double> twinkle;

  bool get isDay => minutes >= sunrise && minutes < sunset;

  static List<Color> skyColors(int minutes, int sunrise, int sunset) {
    if (minutes >= sunrise - 80 && minutes < sunrise + 25) {
      return const [Color(0xFF16224F), Color(0xFF6A4A78), Color(0xFFE59A62)];
    }
    if (minutes >= sunset - 35 && minutes < sunset + 60) {
      return const [Color(0xFF232452), Color(0xFF97466A), Color(0xFFE8935A)];
    }
    if (minutes >= sunrise && minutes < sunset) {
      return const [Color(0xFF1F5C9C), Color(0xFF3F84BF), Color(0xFF93BEDD)];
    }
    return const [Color(0xFF070D26), Color(0xFF14224C), Color(0xFF33427A)];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = skyColors(minutes, sunrise, sunset);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );
    if (!isDay) StarsPainter(twinkle, count: 34, fade: .8).paint(canvas, size);
    paintBody(canvas, size);
    paintCity(canvas, size);
  }

  /// The sun or the moon, travelling along its arc.
  void paintBody(Canvas canvas, Size size) {
    final night = 1440 - (sunset - sunrise);
    final passed = isDay ? (minutes - sunrise) / (sunset - sunrise) : ((minutes - sunset + 1440) % 1440) / night;
    final t = passed * entry.value;
    final center = Offset(size.width * (.08 + .84 * t), size.height * (.78 - .58 * sin(pi * t)));
    final glow = isDay ? const Color(0xFFFFE6A8) : const Color(0xFFDDE6FF);
    canvas.drawCircle(
      center,
      64,
      Paint()
        ..shader = RadialGradient(colors: [glow.withValues(alpha: .5), glow.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: 64)),
    );
    if (isDay) {
      canvas.drawCircle(center, 13, Paint()..color = const Color(0xFFFFF3D0));
    } else {
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: center, radius: 13)),
        Path()..addOval(Rect.fromCircle(center: center + const Offset(6, -4), radius: 11)),
      );
      canvas.drawPath(moon, Paint()..color = const Color(0xFFF7F1DC));
    }
  }

  void paintCity(Canvas canvas, Size size) {
    final ground = size.height + 30 * (1 - entry.value);
    final w = size.width;
    final back = Paint()..color = const Color(0xFF0A1230).withValues(alpha: .45);
    final front = Paint()..color = const Color(0xFF070C20).withValues(alpha: .88);

    // far roofs and domes
    final far = Path()..addRect(Rect.fromLTRB(0, ground - 20, w, ground));
    for (final (x, r) in [(.12, 18.0), (.34, 13.0), (.6, 21.0), (.9, 15.0)]) {
      far.addOval(Rect.fromCircle(center: Offset(w * x, ground - 20), radius: r));
    }
    canvas.drawPath(far, back);

    // near mosque: hall, dome and crescent
    final near = Path()..addRect(Rect.fromLTRB(0, ground - 9, w, ground));
    final hall = Offset(w * .22, ground);
    near
      ..addRect(Rect.fromLTRB(hall.dx - 34, ground - 26, hall.dx + 34, ground))
      ..moveTo(hall.dx - 22, ground - 26)
      ..cubicTo(hall.dx - 30, ground - 46, hall.dx - 8, ground - 50, hall.dx, ground - 64)
      ..cubicTo(hall.dx + 8, ground - 50, hall.dx + 30, ground - 46, hall.dx + 22, ground - 26)
      ..close()
      ..addRect(Rect.fromLTRB(hall.dx - .8, ground - 72, hall.dx + .8, ground - 62));
    canvas.drawPath(near, front);

    // Al-Hadba, leaning as it always has
    canvas.save();
    canvas.translate(w * .8, ground);
    final minaret = Path()
      ..addRect(const Rect.fromLTRB(-13, -24, 13, 0))
      ..moveTo(-8.5, -24)
      ..quadraticBezierTo(-6, -60, 2, -92)
      ..lineTo(11.5, -90)
      ..quadraticBezierTo(8.5, -56, 8.5, -24)
      ..close()
      ..addRect(const Rect.fromLTRB(-1, -95, 15, -90))
      ..addRect(const Rect.fromLTRB(4, -104, 11.5, -94))
      ..addOval(Rect.fromCircle(center: const Offset(8, -104), radius: 4.6));
    canvas.drawPath(minaret, front);
    final band = Paint()
      ..color = const Color(0xFFE8C274).withValues(alpha: .35)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final y = -24.0 - i * 11;
      final lean = i * 1.7;
      canvas.drawLine(Offset(-7 + lean, y), Offset(8 + lean * .35, y + .6), band);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SkylinePainter oldDelegate) => oldDelegate.minutes != minutes;
}
