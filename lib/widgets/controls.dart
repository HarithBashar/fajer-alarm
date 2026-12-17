import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/ui_style.dart';
import 'motion.dart';

class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged, this.label});

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: label,
      child: switch (uiStyle) {
        UiStyle.ios => CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: colors.gold),
        UiStyle.macos => Transform.scale(
          scale: .72,
          child: CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: colors.gold),
        ),
        UiStyle.android => Switch(value: value, onChanged: onChanged),
        UiStyle.windows => fluent.ToggleSwitch(checked: value, onChanged: onChanged),
      },
    );
  }
}

class AppSlider extends StatelessWidget {
  const AppSlider({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.label,
  });

  final double value;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      width: double.infinity,
      child: switch (uiStyle) {
        UiStyle.ios || UiStyle.macos => CupertinoSlider(
          value: value,
          max: max,
          divisions: divisions,
          activeColor: colors.gold,
          onChanged: onChanged,
        ),
        UiStyle.android => Slider(value: value, max: max, divisions: divisions, label: label, onChanged: onChanged),
        UiStyle.windows => fluent.Slider(
          value: value,
          max: max,
          divisions: divisions,
          label: label,
          onChanged: onChanged,
        ),
      },
    );
  }
}

class AppSegments<T extends Object> extends StatelessWidget {
  const AppSegments({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return switch (uiStyle) {
      UiStyle.ios || UiStyle.macos => CupertinoSlidingSegmentedControl<T>(
        groupValue: value,
        backgroundColor: colors.text.withValues(alpha: .08),
        thumbColor: colors.isDark ? const Color(0xFF3A4670) : Colors.white,
        onValueChanged: (next) => onChanged(next!),
        children: {
          for (final option in options.entries)
            option.key: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Text(option.value, style: TextStyle(color: colors.text, fontSize: 14)),
            ),
        },
      ),
      UiStyle.android => SegmentedButton<T>(
        showSelectedIcon: false,
        selected: {value},
        onSelectionChanged: (next) => onChanged(next.first),
        segments: [for (final option in options.entries) ButtonSegment(value: option.key, label: Text(option.value))],
      ),
      UiStyle.windows => Wrap(
        spacing: 4,
        children: [
          for (final option in options.entries)
            fluent.ToggleButton(
              checked: option.key == value,
              onChanged: (_) => onChanged(option.key),
              child: Text(option.value),
            ),
        ],
      ),
    };
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 18, color: colors.onGold), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            style: TextStyle(color: colors.onGold, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    return switch (uiStyle) {
      UiStyle.ios => CupertinoButton(
        color: colors.gold,
        borderRadius: BorderRadius.circular(100),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        onPressed: onPressed,
        child: content,
      ),
      UiStyle.macos => CupertinoButton(
        color: colors.gold,
        borderRadius: BorderRadius.circular(8),
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        onPressed: onPressed,
        child: content,
      ),
      UiStyle.android => FilledButton(onPressed: onPressed, child: content),
      UiStyle.windows => fluent.FilledButton(onPressed: onPressed, child: content),
    };
  }
}

class QuietButton extends StatelessWidget {
  const QuietButton({super.key, required this.label, required this.onPressed, this.color});

  final String label;
  final Color? color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.of(context).gold;
    final text = Text(
      label,
      style: TextStyle(color: tint, fontSize: isDesktopUi ? 14 : 16),
    );
    return switch (uiStyle) {
      UiStyle.ios || UiStyle.macos => CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        onPressed: onPressed,
        child: text,
      ),
      UiStyle.android => TextButton(onPressed: onPressed, child: text),
      UiStyle.windows => fluent.HyperlinkButton(onPressed: onPressed, child: text),
    };
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({super.key, required this.icon, required this.label, required this.onPressed, this.color});

  final IconData icon;

  /// Read by screen readers and shown as a tooltip.
  final String label;
  final Color? color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.of(context).gold;
    return switch (uiStyle) {
      UiStyle.ios || UiStyle.macos => Tooltip(
        message: label,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(44),
          onPressed: onPressed,
          child: Icon(icon, color: tint, size: 24),
        ),
      ),
      UiStyle.android => IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(icon, color: tint),
      ),
      UiStyle.windows => fluent.Tooltip(
        message: label,
        child: fluent.IconButton(
          onPressed: onPressed,
          icon: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, color: tint, size: 18),
          ),
        ),
      ),
    };
  }
}

/// The translucent card every group of content sits on.
class AppCard extends StatelessWidget {
  const AppCard({super.key, this.padding = const EdgeInsets.all(16), required this.child});

  final EdgeInsetsGeometry padding;
  final Widget child;

  static BorderRadius get radius => BorderRadius.circular(switch (uiStyle) {
    UiStyle.ios => 26,
    UiStyle.android => 24,
    UiStyle.macos => 12,
    UiStyle.windows => 8,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: radius,
        border: Border.all(color: colors.cardLine, width: .7),
      ),
      child: child,
    );
  }
}

/// One line of a settings-style card.
class AppRow extends StatelessWidget {
  const AppRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.titleColor,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: isDesktopUi ? 44 : 54),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: TextStyle(color: titleColor ?? colors.text, fontSize: 16)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(subtitle!, style: TextStyle(color: colors.dim, fontSize: 13, height: 1.45)),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
    return onTap == null ? row : Pressable(onTap: onTap, scale: .985, child: row);
  }
}

class RowDivider extends StatelessWidget {
  const RowDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: .7, margin: const EdgeInsetsDirectional.only(start: 16), color: AppColors.of(context).cardLine);
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(6, 26, 6, 10),
    child: Text(
      text,
      style: TextStyle(color: AppColors.of(context).dim, fontSize: 15, fontWeight: FontWeight.w600),
    ),
  );
}

/// Asks before something that cannot be undone.
Future<bool> confirm(BuildContext context, {required String title, required String action}) async {
  final strings = Strings.of(context);
  final colors = AppColors.of(context);
  final answer = switch (uiStyle) {
    UiStyle.ios || UiStyle.macos => showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ),
    UiStyle.android => showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action, style: TextStyle(color: colors.danger)),
          ),
        ],
      ),
    ),
    UiStyle.windows => fluent.showDialog<bool>(
      context: context,
      builder: (context) => fluent.ContentDialog(
        title: Text(title),
        actions: [
          fluent.Button(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          fluent.FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ),
  };
  return await answer ?? false;
}

/// Lets the user choose a time with the system's own kind of picker.
Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay start) async {
  if (uiStyle == UiStyle.android) return showTimePicker(context: context, initialTime: start);
  var chosen = start;
  final strings = Strings.of(context);
  final accepted = await openPanel<bool>(
    context,
    height: 340,
    builder: (context) => PanelPage(
      title: strings.time,
      action: strings.done,
      onAction: () => Navigator.pop(context, true),
      child: Center(
        child: TimeWheel(value: start, onChanged: (value) => chosen = value),
      ),
    ),
  );
  return accepted ?? false ? chosen : null;
}

/// The scrolling time wheel on Apple systems and the time box on Windows.
class TimeWheel extends StatefulWidget {
  const TimeWheel({super.key, required this.value, required this.onChanged});

  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  State<TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<TimeWheel> {
  late TimeOfDay value = widget.value;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final moment = DateTime(2000, 1, 1, value.hour, value.minute);

    // windows
    if (uiStyle == UiStyle.windows) {
      return fluent.TimePicker(selected: moment, onChanged: change);
    }

    // android
    if (uiStyle == UiStyle.android) {
      final clock = ClockText(value.hour * 60 + value.minute, Strings.of(context));
      return Pressable(
        onTap: openDial,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            RollingText(
              clock.digits,
              style: TextStyle(fontSize: 72, fontWeight: FontWeight.w300, color: colors.text),
            ),
            const SizedBox(width: 10),
            Text(clock.period, style: TextStyle(fontSize: 24, color: colors.dim)),
          ],
        ),
      );
    }

    // ios and macos
    return SizedBox(
      height: 210,
      child: CupertinoTheme(
        data: CupertinoThemeData(
          brightness: colors.isDark ? Brightness.dark : Brightness.light,
          textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: TextStyle(color: colors.text, fontSize: 23)),
        ),
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          initialDateTime: moment,
          onDateTimeChanged: change,
        ),
      ),
    );
  }

  void change(DateTime moment) {
    setState(() => value = TimeOfDay(hour: moment.hour, minute: moment.minute));
    widget.onChanged(value);
  }

  Future<void> openDial() async {
    final next = await showTimePicker(context: context, initialTime: value);
    if (next != null) change(DateTime(2000, 1, 1, next.hour, next.minute));
  }
}

/// Opens an editor the way the system does: a sheet on iPhone, a full page on
/// Android, and a dialog on computers.
Future<T?> openPanel<T>(BuildContext context, {required WidgetBuilder builder, double height = 720}) {
  final colors = AppColors.of(context);
  final size = MediaQuery.sizeOf(context);
  return switch (uiStyle) {
    UiStyle.ios => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.sheet,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 480),
        reverseDuration: Duration(milliseconds: 300),
        curve: settle,
      ),
      shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(38))),
      constraints: BoxConstraints(maxWidth: 640, maxHeight: height < 500 ? height : double.infinity),
      builder: builder,
    ),
    UiStyle.android => Navigator.of(context).push<T>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => Material(color: colors.sheet, child: builder(context)),
      ),
    ),
    UiStyle.macos || UiStyle.windows => showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: Strings.of(context).cancel,
      barrierColor: Colors.black45,
      transitionDuration: const Duration(milliseconds: 280),
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: settle, reverseCurve: Curves.easeIn);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween(begin: .95, end: 1.0).animate(curved), child: child),
        );
      },
      pageBuilder: (context, _, _) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 520, maxHeight: (size.height * .92).clamp(0, height)),
          child: Material(
            color: colors.sheet,
            elevation: 24,
            clipBehavior: Clip.antiAlias,
            borderRadius: AppCard.radius,
            child: builder(context),
          ),
        ),
      ),
    ),
  };
}

/// Title bar and body of a panel: cancel on one side, the action on the other.
class PanelPage extends StatelessWidget {
  const PanelPage({super.key, required this.title, this.action, this.onAction, required this.child});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = Strings.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          children: [
            // title bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: QuietButton(
                        label: action == null ? strings.done : strings.cancel,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.text, fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(
                    width: 96,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: action == null ? null : PrimaryButton(label: action!, onPressed: onAction),
                    ),
                  ),
                ],
              ),
            ),

            // body
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// A short message that slides in and leaves by itself.
void showMessage(BuildContext context, String text) {
  final colors = AppColors.of(context);
  if (uiStyle == UiStyle.android) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
    return;
  }
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => Positioned(
      left: 24,
      right: 24,
      top: MediaQuery.paddingOf(context).top + 12,
      child: Center(
        child: Toast(text: text, colors: colors, onGone: () => entry.remove()),
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
}

class Toast extends StatefulWidget {
  const Toast({super.key, required this.text, required this.colors, required this.onGone});

  final String text;
  final AppColors colors;
  final VoidCallback onGone;

  @override
  State<Toast> createState() => _ToastState();
}

class _ToastState extends State<Toast> with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    run();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: controller, curve: settle);
    return FadeTransition(
      opacity: controller,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -.8), end: Offset.zero).animate(curved),
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: widget.colors.sheet,
            elevation: 12,
            borderRadius: BorderRadius.circular(isDesktopUi ? 10 : 22),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              child: Text(widget.text, style: TextStyle(color: widget.colors.text, fontSize: 15)),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> run() async {
    await controller.forward();
    await Future<void>.delayed(const Duration(milliseconds: 2800));
    if (!mounted) return;
    await controller.reverse();
    if (mounted) widget.onGone();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

/// The arrow at the end of a row that opens a page: it points left in Arabic
/// and right in English.
class ForwardArrow extends StatelessWidget {
  const ForwardArrow({super.key, this.color, this.size = 16});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Icon(
        rtl ? AppIcons.chevronLeft : AppIcons.chevronRight,
        color: color ?? AppColors.of(context).dim,
        size: size,
      ),
    );
  }
}

/// Back button for computers, pointing right in Arabic and left in English.
class BackArrowButton extends StatelessWidget {
  const BackArrowButton({super.key});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AppIconButton(
        icon: rtl ? AppIcons.chevronRight : AppIcons.chevronLeft,
        label: Strings.of(context).back,
        color: AppColors.of(context).text,
        onPressed: () => Navigator.maybePop(context),
      ),
    );
  }
}
