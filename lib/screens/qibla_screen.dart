import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page_frame.dart';

const double kaabaLatitude = 21.422487;
const double kaabaLongitude = 39.826206;

/// Direction of the Kaaba from a place, in degrees clockwise from true north.
double qiblaBearing(double latitude, double longitude) {
  final from = latitude * pi / 180;
  final to = kaabaLatitude * pi / 180;
  final delta = (kaabaLongitude - longitude) * pi / 180;
  final y = sin(delta) * cos(to);
  final x = cos(from) * sin(to) - sin(from) * cos(to) * cos(delta);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> with SingleTickerProviderStateMixin {
  StreamSubscription<double>? compass;
  late final Ticker ticker;

  /// True north heading of the device, or null without a compass.
  double? target;
  double shown = 0;
  bool wasFacing = false;

  /// The 5 degree step of the dial last felt, for the ticking haptics.
  int lastTick = 0;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(follow);
    if (app.native.hasAlarms) {
      compass = app.native.heading().listen((magnetic) {
        target = (magnetic + app.times.city.declination) % 360;
        if (!ticker.isActive) ticker.start();
      }, onError: (_) => setState(() => target = null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final city = app.times.city;
    final bearing = qiblaBearing(city.latitude, city.longitude);
    final hasCompass = target != null;
    final heading = hasCompass ? shown : 0.0;
    final offset = ((bearing - heading + 540) % 360) - 180;
    final facing = hasCompass && offset.abs() < 4;
    return PageFrame(
      title: strings.qibla,
      children: [
        // dial
        Reveal(
          child: AspectRatio(
            aspectRatio: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (facing ? colors.green : colors.gold).withValues(alpha: facing ? .55 : .12),
                      blurRadius: facing ? 60 : 30,
                      spreadRadius: facing ? 6 : 0,
                    ),
                  ],
                ),
                child: Semantics(
                  label: strings.qiblaDegrees(bearing.round()),
                  child: CustomPaint(
                    painter: CompassPainter(
                      heading: heading,
                      bearing: bearing,
                      colors: colors,
                      facing: facing,
                      north: strings.isArabic ? 'ش' : 'N',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // reading
        Reveal(
          index: 1,
          child: Column(
            children: [
              RollingText(
                '${bearing.round()}°',
                style: TextStyle(color: colors.text, fontSize: 44, fontWeight: FontWeight.w300),
              ),
              Text(strings.qiblaDegrees(bearing.round()), style: TextStyle(color: colors.dim)),
              Text(strings.fromCity(city.name[strings.language]!), style: TextStyle(color: colors.dim)),
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: Text(
                  !hasCompass ? strings.qiblaStatic : (facing ? strings.qiblaFacing : strings.qiblaTurn),
                  key: ValueKey('$hasCompass$facing'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: facing ? colors.green : colors.text,
                    fontSize: 16,
                    fontWeight: facing ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              if (hasCompass) ...[
                const SizedBox(height: 18),
                AppCard(
                  child: Text(strings.qiblaCalibrate, style: TextStyle(color: colors.dim, fontSize: 13)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Eases the dial towards the sensor so it glides instead of jittering.
  void follow(Duration _) {
    final goal = target;
    if (goal == null) return;
    final difference = ((goal - shown + 540) % 360) - 180;
    if (difference.abs() < .05) return;
    setState(() => shown = (shown + difference * .14 + 360) % 360);
    feel();
  }

  /// A light tick at every 5 degrees the dial turns, like the detents of a
  /// real compass, and a firm double pulse when the qibla is reached.
  void feel() {
    final city = app.times.city;
    final offset = ((qiblaBearing(city.latitude, city.longitude) - shown + 540) % 360) - 180;
    final facing = offset.abs() < 4;
    final tick = (shown / 5).floor();
    if (facing && !wasFacing) {
      HapticFeedback.heavyImpact();
      Future<void>.delayed(const Duration(milliseconds: 120), HapticFeedback.heavyImpact);
    } else if (!facing && tick != lastTick) {
      // Ticks grow firmer as the arrow nears the qibla.
      offset.abs() < 25 ? HapticFeedback.lightImpact() : HapticFeedback.selectionClick();
    }
    wasFacing = facing;
    lastTick = tick;
  }

  @override
  void dispose() {
    compass?.cancel();
    ticker.dispose();
    super.dispose();
  }
}

class CompassPainter extends CustomPainter {
  CompassPainter({
    required this.heading,
    required this.bearing,
    required this.colors,
    required this.facing,
    required this.north,
  });

  final double heading;
  final double bearing;
  final AppColors colors;
  final bool facing;
  final String north;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(center, radius, Paint()..color = colors.card);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = colors.cardLine,
    );

    // the dial turns against the phone
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-heading * pi / 180);
    for (var d = 0; d < 360; d += 5) {
      final major = d % 30 == 0;
      final outer = Offset.fromDirection((d - 90) * pi / 180, radius - 10);
      final inner = Offset.fromDirection((d - 90) * pi / 180, radius - (major ? 26 : 17));
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = (d == 0 ? colors.danger : colors.dim).withValues(alpha: major ? .9 : .4)
          ..strokeWidth = major ? 2 : 1,
      );
    }
    final label = TextPainter(
      text: TextSpan(
        text: north,
        style: TextStyle(color: colors.danger, fontSize: 18, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(-label.width / 2, -radius + 32));

    // Kaaba marker and the arrow towards it
    canvas.rotate(bearing * pi / 180);
    final tip = Offset(0, -radius + 44);
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(-16, -radius * .18)
      ..lineTo(0, -radius * .26)
      ..lineTo(16, -radius * .18)
      ..close();
    canvas.drawPath(
      arrow,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: facing
              ? [colors.green, colors.green.withValues(alpha: .3)]
              : [colors.gold, colors.gold.withValues(alpha: .25)],
        ).createShader(Rect.fromPoints(tip, Offset(0, -radius * .18))),
    );
    final kaaba = Rect.fromCenter(center: Offset(0, -radius - 2), width: 22, height: 22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaaba, const Radius.circular(3)),
      Paint()..color = const Color(0xFF14110C),
    );
    canvas.drawRect(
      Rect.fromLTWH(kaaba.left, kaaba.top + 5, kaaba.width, 3.5),
      Paint()..color = const Color(0xFFE2B95E),
    );
    canvas.restore();

    // centre
    canvas.drawCircle(center, 7, Paint()..color = facing ? colors.green : colors.gold);
  }

  @override
  bool shouldRepaint(CompassPainter oldDelegate) =>
      oldDelegate.heading != heading || oldDelegate.facing != facing || oldDelegate.colors != colors;
}
