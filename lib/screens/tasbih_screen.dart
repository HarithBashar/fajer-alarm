import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../services/tasbih_service.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';

/// A white pearl waits in the middle of a thin round string. Each tap sends
/// it onto the string; every fifth pearl is golden and engraved, and a full
/// string of thirty floats away for a new one.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> with SingleTickerProviderStateMixin {
  late final AnimationController frames;
  final Stopwatch clock = Stopwatch()..start();

  /// When each recent pearl left the middle, by its number since the reset.
  final Map<int, int> leftAt = {};
  int? lastTap;

  /// When the last full string starts to float away.
  int? strandDoneAt;

  @override
  void initState() {
    super.initState();
    frames = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final tasbih = app.tasbih;
    return Scaffold(
      backgroundColor: AppColors.night.sky.first,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.15),
            radius: 1.1,
            colors: [const Color(0xFF1E2B57), AppColors.night.sky[1], AppColors.night.sky.first],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: tasbih,
            builder: (context, _) => Column(
              children: [
                // top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                  child: Row(
                    children: [
                      AppIconButton(
                        icon: AppIcons.close,
                        label: strings.back,
                        color: AppColors.night.text,
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          strings.tasbih,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.night.text, fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                      ),
                      AppIconButton(
                        icon: AppIcons.restart,
                        label: strings.resetCount,
                        color: AppColors.night.text,
                        onPressed: tasbih.count == 0 ? null : reset,
                      ),
                    ],
                  ),
                ),

                // everything below the bar counts a pearl when touched
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => count(),
                    child: Column(
                      children: [
                        // string and pearls
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: '${strings.tasbih}: ${tasbih.count}',
                            onTap: count,
                            child: RepaintBoundary(
                              child: CustomPaint(
                                size: Size.infinite,
                                painter: StrandPainter(
                                  repaint: frames,
                                  clock: clock,
                                  count: tasbih.count,
                                  leftAt: leftAt,
                                  lastTap: lastTap,
                                  strandDoneAt: strandDoneAt,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // pearls on this string
                        RollingText(
                          '${tasbih.onStrand}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 54,
                            fontWeight: FontWeight.w300,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          '/ ${TasbihService.perStrand}',
                          style: TextStyle(color: AppColors.night.dim, fontSize: 14),
                        ),
                        const SizedBox(height: 18),

                        // strands and total
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Expanded(
                                child: TasbihStat(value: tasbih.strands, label: strings.strands, color: colors.gold),
                              ),
                              Container(width: .7, height: 34, color: Colors.white.withValues(alpha: .15)),
                              Expanded(
                                child: TasbihStat(
                                  value: tasbih.count,
                                  label: strings.total,
                                  color: AppColors.night.text,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // hint, until the first pearl
                        AnimatedOpacity(
                          opacity: tasbih.count == 0 ? 1 : 0,
                          duration: const Duration(milliseconds: 500),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                            child: Text(strings.tasbihHint, style: TextStyle(color: AppColors.night.dim, fontSize: 14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void count() {
    final now = clock.elapsedMilliseconds;
    final number = app.tasbih.count;
    leftAt[number] = now;
    leftAt.removeWhere((key, _) => key < number - TasbihService.perStrand);
    lastTap = now;
    app.tasbih.add();
    final position = number % TasbihService.perStrand;
    if (position == TasbihService.perStrand - 1) {
      // The last pearl lands first, then the string floats away.
      strandDoneAt = now + StrandPainter.flight;
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(milliseconds: StrandPainter.flight), HapticFeedback.heavyImpact);
    } else if ((position + 1) % 5 == 0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> reset() async {
    final strings = Strings.of(context);
    if (!await confirm(context, title: strings.resetQuestion, action: strings.resetCount)) return;
    setState(() {
      leftAt.clear();
      lastTap = null;
      strandDoneAt = null;
    });
    app.tasbih.reset();
  }

  @override
  void dispose() {
    frames.dispose();
    super.dispose();
  }
}

class TasbihStat extends StatelessWidget {
  const TasbihStat({super.key, required this.value, required this.label, required this.color});

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        RollingText(
          '$value',
          style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w600),
        ),
        Text(label, style: TextStyle(color: AppColors.night.dim, fontSize: 12.5)),
      ],
    );
  }
}

/// Draws the string, the pearls on it, the ones in flight and the pearl
/// waiting in the middle, all from the time on [clock].
class StrandPainter extends CustomPainter {
  StrandPainter({
    required Listenable repaint,
    required this.clock,
    required this.count,
    required this.leftAt,
    required this.lastTap,
    required this.strandDoneAt,
  }) : super(repaint: repaint);

  final Stopwatch clock;
  final int count;
  final Map<int, int> leftAt;
  final int? lastTap;
  final int? strandDoneAt;

  /// Milliseconds a pearl takes from the middle to the string.
  static const int flight = 460;
  static const int farewell = 950;
  static const int perStrand = TasbihService.perStrand;

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock.elapsedMilliseconds;
    final center = Offset(size.width / 2, size.height / 2 + 10);
    final ring = min(min(size.width, size.height) * .4, 180.0);
    final bead = min(ring * pi / (perStrand + 1) * .78, 13.0);
    final middle = min(ring * .34, 54.0);
    final breath = sin(now / 4000 * 2 * pi);

    // A full string stays until its last pearl has landed.
    final holding = count > 0 && count % perStrand == 0 && strandDoneAt != null && now < strandDoneAt!;
    final first = holding ? count - perStrand : count - count % perStrand;
    final onString = holding ? perStrand : count % perStrand;

    // the old string floating away
    final done = strandDoneAt;
    if (done != null && now >= done && now < done + farewell) {
      final t = Curves.easeOutCubic.transform((now - done) / farewell);
      canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: 1 - t));
      canvas.translate(center.dx, center.dy);
      canvas.scale(1 + t * .35);
      canvas.rotate(t * .5);
      canvas.translate(-center.dx, -center.dy);
      drawString(canvas, center, ring, 1);
      for (var i = 0; i < perStrand; i++) {
        drawPearl(canvas, slot(center, ring, i), bead, special: isSpecial(i));
      }
      canvas.restore();
    }

    // the string, drawn in again after a full one left
    final drawIn = holding || done == null ? 1.0 : ((now - done - 250) / 750).clamp(0.0, 1.0);
    drawString(canvas, center, ring, Curves.easeInOutCubic.transform(drawIn));

    // pearls on the string and on their way to it
    for (var i = 0; i < onString; i++) {
      final target = slot(center, ring, i);
      final started = leftAt[first + i];
      final t = started == null ? 1.0 : ((now - started) / flight).clamp(0.0, 1.0);
      if (t >= 1) {
        drawPearl(canvas, target, bead, special: isSpecial(i));
        continue;
      }
      // An arc rather than a straight line, curving with the string.
      final eased = Curves.easeInOutCubic.transform(t);
      final away = target - center;
      final bend = Offset(-away.dy, away.dx) * .22;
      final control = center + away * .5 + bend;
      final position = Offset(
        pow(1 - eased, 2) * center.dx + 2 * (1 - eased) * eased * control.dx + pow(eased, 2) * target.dx,
        pow(1 - eased, 2) * center.dy + 2 * (1 - eased) * eased * control.dy + pow(eased, 2) * target.dy,
      );
      final radius = middle + (bead - middle) * Curves.easeOutBack.transform(t);
      drawPearl(canvas, position, max(radius, bead * .6), special: isSpecial(i));
    }

    // the waiting pearl, growing in after each tap and breathing softly
    final next = count % perStrand;
    final grow = lastTap == null ? 1.0 : ((now - lastTap! - 140) / 420).clamp(0.0, 1.0);
    final scale = Curves.easeOutBack.transform(grow);
    if (scale > 0) {
      final glow = middle * (1.5 + breath * .08) * scale;
      canvas.drawCircle(
        center,
        glow,
        Paint()
          ..shader = RadialGradient(
            colors: [
              (isSpecial(next) ? const Color(0xFFE8C274) : Colors.white).withValues(alpha: .22),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: center, radius: glow)),
      );
      drawPearl(canvas, center, middle * scale * (1 + breath * .012), special: isSpecial(next));
    }
  }

  static bool isSpecial(int index) => (index + 1) % 5 == 0;

  /// Thirty places around the string, after the long imam bead at the top.
  static Offset slot(Offset center, double ring, int index) {
    final angle = -pi / 2 + (index + 1) * 2 * pi / (perStrand + 1);
    return center + Offset(cos(angle), sin(angle)) * ring;
  }

  void drawString(Canvas canvas, Offset center, double ring, double progress) {
    if (progress <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: ring);
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * progress,
      false,
      Paint()
        ..color = const Color(0xFFE8C274).withValues(alpha: .18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * progress,
      false,
      Paint()
        ..color = const Color(0xFFF3E3BE).withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // the imam bead and its tassel at the top
    final top = center - Offset(0, ring);
    final shown = Curves.easeOutBack.transform(progress);
    canvas.save();
    canvas.translate(top.dx, top.dy);
    canvas.scale(shown);
    final tassel = Paint()
      ..color = const Color(0xFFE8C274).withValues(alpha: .7)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    for (var k = -3; k <= 3; k++) {
      canvas.drawLine(const Offset(0, -14), Offset(k * 3.2, -38 + k.abs() * 2.5), tassel);
    }
    canvas.drawCircle(const Offset(0, -14), 3.2, Paint()..color = const Color(0xFFE8C274));
    final imam = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 13, height: 24),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      imam,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF1C9), Color(0xFFE8C274), Color(0xFF9C7425)],
        ).createShader(imam.outerRect),
    );
    canvas.restore();
  }

  /// A pearl with its soft shadow, sheen and highlight. Every fifth one is
  /// gold, with an engraved eight-pointed star.
  void drawPearl(Canvas canvas, Offset at, double radius, {required bool special}) {
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: at, radius: radius);

    // shadow
    canvas.drawCircle(
      at + Offset(0, radius * .28),
      radius * .95,
      Paint()
        ..color = Colors.black.withValues(alpha: .35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * .35),
    );

    // body
    canvas.drawCircle(
      at,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          radius: 1,
          colors: special
              ? const [Color(0xFFFFF4D2), Color(0xFFE8C274), Color(0xFF8E6820)]
              : const [Colors.white, Color(0xFFF1EDE4), Color(0xFFC9C1B4)],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );

    // a faint rainbow sheen at the edge, as real pearls have
    canvas.drawCircle(
      at,
      radius * .92,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * .12
        ..shader = SweepGradient(
          colors: [
            const Color(0xFFFFD6E8).withValues(alpha: special ? .1 : .35),
            const Color(0xFFD6ECFF).withValues(alpha: special ? .1 : .35),
            const Color(0xFFFFF4D6).withValues(alpha: special ? .1 : .3),
            const Color(0xFFFFD6E8).withValues(alpha: special ? .1 : .35),
          ],
        ).createShader(rect),
    );

    // engraving on the golden pearls
    if (special) {
      final star = Paint()
        ..color = const Color(0xFF6E4E12).withValues(alpha: .75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(radius * .09, .8);
      final side = radius * .52;
      for (final turn in [0.0, pi / 4]) {
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(turn);
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: side * 1.4, height: side * 1.4), star);
        canvas.restore();
      }
      canvas.drawCircle(at, radius * .2, star);
      canvas.drawCircle(at, radius * .82, star..strokeWidth = max(radius * .05, .6));
    }

    // highlight
    canvas.drawOval(
      Rect.fromCenter(center: at + Offset(-radius * .34, -radius * .4), width: radius * .62, height: radius * .44),
      Paint()
        ..color = Colors.white.withValues(alpha: .85)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * .08),
    );
  }

  @override
  bool shouldRepaint(StrandPainter oldDelegate) => true;
}
