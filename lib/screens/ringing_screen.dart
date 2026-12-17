import 'dart:async';
import 'dart:math';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/ui_style.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/sky.dart';

enum RingPhase { ringing, challenge, done }

/// The full screen shown while an alarm rings, with the squares challenge.
class RingingScreen extends StatefulWidget {
  const RingingScreen({
    super.key,
    required this.title,
    required this.body,
    required this.challenge,
    required this.onStop,
  });

  final String title;
  final String body;
  final bool challenge;
  final VoidCallback onStop;

  static const int squares = 5;

  @override
  State<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends State<RingingScreen> with TickerProviderStateMixin {
  late final AnimationController breathe;
  late final AnimationController twinkle;
  late final AnimationController burst;
  late Timer clock;
  RingPhase phase = RingPhase.ringing;
  final Random random = Random();
  int tapped = 0;
  Alignment square = Alignment.center;
  Alignment burstAt = Alignment.center;

  @override
  void initState() {
    super.initState();
    breathe = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    twinkle = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
    burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
    clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final now = DateTime.now();
    final clockText = ClockText(now.hour * 60 + now.minute, strings);
    final padding = MediaQuery.paddingOf(context);
    final isChallenge = phase == RingPhase.challenge;
    final ink = isChallenge ? const Color(0xFF2A1E05) : Colors.white;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isChallenge ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // background: night sky while ringing, glowing white for the challenge
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 700),
                child: isChallenge
                    ? AnimatedBuilder(
                        key: const ValueKey('white'),
                        animation: breathe,
                        builder: (context, _) => DecoratedBox(
                          position: DecorationPosition.background,
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              radius: 1.15,
                              colors: [
                                Colors.white,
                                Color.lerp(const Color(0xFFFFF6DE), Colors.white, breathe.value)!,
                                const Color(0xFFFFE7AE),
                              ],
                              stops: const [0, .55, 1],
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      )
                    : DecoratedBox(
                        key: const ValueKey('night'),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF040817), Color(0xFF111F49), Color(0xFF3A2D57)],
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CustomPaint(painter: StarsPainter(twinkle, count: 70, fade: .7)),
                            AnimatedBuilder(
                              animation: breathe,
                              builder: (context, _) => DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: const Alignment(0, .95),
                                    radius: .9 + .25 * breathe.value,
                                    colors: [
                                      const Color(0xFFE8A55C).withValues(alpha: .55 + .2 * breathe.value),
                                      const Color(0xFFE8A55C).withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),

              // clock and titles
              AnimatedPositioned(
                duration: const Duration(milliseconds: 600),
                curve: settle,
                top: padding.top + (isChallenge ? 90 : 130),
                left: 24,
                right: 24,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 400),
                  opacity: phase == RingPhase.done ? 0 : 1,
                  child: Column(
                    children: [
                      if (!isChallenge) ...[
                        Text(widget.title, style: TextStyle(color: ink.withValues(alpha: .85), fontSize: 20)),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              RollingText(
                                clockText.digits,
                                style: TextStyle(color: ink, fontSize: 96, fontWeight: FontWeight.w200, height: 1.1),
                              ),
                              const SizedBox(width: 8),
                              Text(clockText.period, style: TextStyle(color: ink.withValues(alpha: .7), fontSize: 26)),
                            ],
                          ),
                        ),
                        Text(widget.body, style: TextStyle(color: ink.withValues(alpha: .7), fontSize: 16)),
                        const SizedBox(height: 28),
                        Text(strings.prayerBetter, style: naskh.copyWith(color: const Color(0xFFF2D28F), fontSize: 26)),
                      ] else ...[
                        Text(
                          strings.tapSquare,
                          style: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < RingingScreen.squares; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                curve: settle,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: i < tapped ? 26 : 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: i < tapped ? const Color(0xFFC08A1E) : const Color(0x332A1E05),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // squares
              if (isChallenge)
                Positioned.fill(
                  top: padding.top + 190,
                  bottom: padding.bottom + 30,
                  left: 24,
                  right: 24,
                  child: Stack(
                    children: [
                      AnimatedBuilder(
                        animation: burst,
                        builder: (context, _) => !burst.isAnimating
                            ? const SizedBox.shrink()
                            : Align(
                                alignment: burstAt,
                                child: IgnorePointer(
                                  child: Opacity(
                                    opacity: 1 - burst.value,
                                    child: Container(
                                      width: 96 + 140 * burst.value,
                                      height: 96 + 140 * burst.value,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(26 + 40 * burst.value),
                                        border: Border.all(
                                          color: const Color(0xFFC08A1E),
                                          width: 3 * (1 - burst.value) + .5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      AnimatedAlign(
                        alignment: square,
                        duration: const Duration(milliseconds: 1),
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey(tapped),
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 520),
                          curve: Curves.elasticOut,
                          builder: (context, value, child) => Transform.scale(scale: value, child: child),
                          child: Pressable(
                            onTap: tapSquare,
                            scale: .9,
                            semanticLabel: '${strings.tapSquare} ${tapped + 1}/${RingingScreen.squares}',
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFFF0C766), Color(0xFFB87D12)],
                                ),
                                borderRadius: BorderRadius.circular(26),
                                boxShadow: const [BoxShadow(color: Color(0x80E3A93A), blurRadius: 40, spreadRadius: 4)],
                              ),
                              child: Center(
                                child: Text(
                                  '${tapped + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // good morning
              IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: phase == RingPhase.done ? 1 : 0,
                  child: Center(
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 900),
                      curve: settle,
                      scale: phase == RingPhase.done ? 1 : .85,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.prayer(.fajr), size: 54, color: const Color(0xFFC08A1E)),
                          const SizedBox(height: 14),
                          Text(
                            strings.wakeDone,
                            style: TextStyle(color: ink, fontSize: 30, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // stop control
              if (phase == RingPhase.ringing)
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: padding.bottom + 44,
                  child: Reveal(
                    index: 3,
                    offset: 40,
                    child: Center(
                      child: widget.challenge
                          ? PrimaryButton(label: strings.openChallenge, icon: AppIcons.play, onPressed: startChallenge)
                          : switch (uiStyle) {
                              UiStyle.ios || UiStyle.macos => SlideToStop(label: strings.slideToStop, onStop: finish),
                              UiStyle.android => SizedBox(
                                width: 104,
                                height: 104,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    shape: const CircleBorder(),
                                    backgroundColor: const Color(0xFFE8C274),
                                    foregroundColor: const Color(0xFF1C1503),
                                  ),
                                  onPressed: finish,
                                  child: Text(
                                    strings.stop,
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                              UiStyle.windows => SizedBox(
                                width: 260,
                                height: 48,
                                child: fluent.FilledButton(onPressed: finish, child: Text(strings.stop)),
                              ),
                            },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void startChallenge() {
    setState(() {
      phase = RingPhase.challenge;
      tapped = 0;
      square = randomSpot();
    });
  }

  Alignment randomSpot() {
    // Always far enough from the last square that the eyes have to move.
    while (true) {
      final next = Alignment(random.nextDouble() * 1.8 - .9, random.nextDouble() * 1.8 - .9);
      final dx = next.x - square.x, dy = next.y - square.y;
      if (dx * dx + dy * dy > .5) return next;
    }
  }

  void tapSquare() {
    HapticFeedback.mediumImpact();
    burstAt = square;
    burst.forward(from: 0);
    if (tapped + 1 >= RingingScreen.squares) {
      setState(() => tapped = RingingScreen.squares);
      finish();
      return;
    }
    setState(() {
      tapped++;
      square = randomSpot();
    });
  }

  Future<void> finish() async {
    HapticFeedback.heavyImpact();
    setState(() => phase = RingPhase.done);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) widget.onStop();
  }

  @override
  void dispose() {
    clock.cancel();
    breathe.dispose();
    twinkle.dispose();
    burst.dispose();
    super.dispose();
  }
}

/// The "slide to stop" track of the Clock app.
class SlideToStop extends StatefulWidget {
  const SlideToStop({super.key, required this.label, required this.onStop});

  final String label;
  final VoidCallback onStop;

  @override
  State<SlideToStop> createState() => _SlideToStopState();
}

class _SlideToStopState extends State<SlideToStop> with TickerProviderStateMixin {
  late final AnimationController shimmer;
  late final AnimationController back;
  double drag = 0;
  bool stopped = false;

  static const double width = 300;
  static const double knob = 62;

  @override
  void initState() {
    super.initState();
    shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
    back = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))
      ..addListener(() => setState(() => drag = drag * (1 - back.value)));
  }

  @override
  Widget build(BuildContext context) {
    final travel = width - knob - 8;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      label: widget.label,
      onTap: stop,
      child: Container(
        width: width,
        height: knob + 8,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.white.withValues(alpha: .18)),
        ),
        child: Stack(
          children: [
            // shimmering hint
            Center(
              child: Opacity(
                opacity: (1 - drag / travel).clamp(0, 1),
                child: AnimatedBuilder(
                  animation: shimmer,
                  builder: (context, child) => ShaderMask(
                    shaderCallback: (rect) => LinearGradient(
                      colors: const [Colors.white38, Colors.white, Colors.white38],
                      stops: const [0, .5, 1],
                      transform: SlideGradient((isRtl ? -1 : 1) * (shimmer.value * 2 - 1)),
                    ).createShader(rect),
                    child: child,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: knob),
                    child: Text(widget.label, style: const TextStyle(color: Colors.white, fontSize: 18)),
                  ),
                ),
              ),
            ),

            // knob
            PositionedDirectional(
              start: drag,
              top: 0,
              child: GestureDetector(
                onHorizontalDragUpdate: (details) {
                  back.stop();
                  final delta = isRtl ? -details.delta.dx : details.delta.dx;
                  setState(() => drag = (drag + delta).clamp(0, travel));
                },
                onHorizontalDragEnd: (_) => drag > travel * .82 ? stop() : back.forward(from: 0),
                child: Container(
                  width: knob,
                  height: knob,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(AppIcons.alarms, color: const Color(0xFF1B2A55)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void stop() {
    if (stopped) return;
    stopped = true;
    widget.onStop();
  }

  @override
  void dispose() {
    shimmer.dispose();
    back.dispose();
    super.dispose();
  }
}

class SlideGradient extends GradientTransform {
  const SlideGradient(this.shift);

  final double shift;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * shift, 0, 0);
}
