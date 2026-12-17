import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The app's one spring-like curve, so everything settles the same way.
const Curve settle = Cubic(.2, .9, .25, 1);

bool reduceMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Fades and lifts its child into place. Give neighbours rising [index]es to
/// make them arrive one after the other.
class Reveal extends StatefulWidget {
  const Reveal({super.key, this.index = 0, this.offset = 22, required this.child});

  final int index;
  final double offset;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final Animation<double> animation;
  Timer? delay;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
    animation = CurvedAnimation(parent: controller, curve: settle);
    delay = Timer(Duration(milliseconds: 45 * widget.index.clamp(0, 9)), controller.forward);
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: animation,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: animation.value.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, (1 - animation.value) * widget.offset), child: child),
      ),
    );
  }

  @override
  void dispose() {
    delay?.cancel();
    controller.dispose();
    super.dispose();
  }
}

/// Shrinks slightly under the finger and springs back.
class Pressable extends StatefulWidget {
  const Pressable({super.key, this.onTap, this.scale = .97, this.semanticLabel, this.selected, required this.child});

  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;
  final bool? selected;
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool isDown = false;
  bool hasFocus = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      selected: widget.selected,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.semanticLabel == null ? null : widget.onTap,
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        mouseCursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        onShowFocusHighlight: (value) => setState(() => hasFocus = value),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.onTap == null ? null : (_) => setState(() => isDown = true),
          onTapCancel: () => setState(() => isDown = false),
          onTapUp: (_) => setState(() => isDown = false),
          onTap: widget.onTap == null ? null : tap,
          child: AnimatedScale(
            scale: isDown ? widget.scale : 1,
            duration: Duration(milliseconds: isDown ? 90 : 380),
            curve: isDown ? Curves.easeOut : Curves.easeOutBack,
            child: AnimatedOpacity(
              opacity: hasFocus ? .75 : 1,
              duration: const Duration(milliseconds: 150),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }

  void tap() {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }
}

/// Text whose characters roll to their new value, for clocks and counters.
class RollingText extends StatelessWidget {
  const RollingText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final digits = style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, char) in text.split('').indexed)
              ClipRect(
                child: AnimatedSwitcher(
                  // Counted from the right, so a digit keeps its place when the
                  // number grows.
                  key: ValueKey(text.length - i),
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: settle,
                  switchOutCurve: Curves.easeIn,
                  // The new character rises from below while the old one leaves upwards.
                  transitionBuilder: (child, animation) {
                    final incoming = child.key == ValueKey(char);
                    final offset = Tween(begin: Offset(0, incoming ? .6 : -.6), end: Offset.zero);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(position: offset.animate(animation), child: child),
                    );
                  },
                  child: Text(char, key: ValueKey(char), style: digits),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
