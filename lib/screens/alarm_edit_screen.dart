import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/alarm.dart';
import '../models/prayer.dart';
import '../services/app_services.dart';
import '../services/digits.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/ui_style.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import 'ringing_screen.dart';
import 'sounds_screen.dart';

/// Creates or changes one alarm. Pops with the saved alarm.
class AlarmEditScreen extends StatefulWidget {
  const AlarmEditScreen({super.key, required this.alarm});

  final Alarm alarm;

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  late Alarm draft = widget.alarm;
  late final TextEditingController label = TextEditingController(text: widget.alarm.label);
  late final bool isNew = !app.alarms.alarms.any((a) => a.id == widget.alarm.id);

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final prayer = draft.prayer;
    final planner = app.alarms.planner;
    final ringAt = planner.next(draft.copyWith(enabled: true, days: everyDay));
    final ringClock = ringAt == null ? null : ClockText(ringAt.hour * 60 + ringAt.minute, strings);
    final sound = app.sounds.byId(draft.soundId);
    return PanelPage(
      title: isNew ? strings.newAlarm : strings.editAlarm,
      action: strings.save,
      onAction: save,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // kind
          Center(
            child: AppSegments<bool>(
              value: prayer != null,
              options: {true: strings.prayerAlarm, false: strings.customAlarm},
              onChanged: (isPrayer) => setState(
                () => draft = isPrayer
                    ? draft.copyWith(prayer: Prayer.fajr)
                    : draft.copyWith(clearPrayer: true, hour: ringAt?.hour, minute: ringAt?.minute),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // time
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            switchInCurve: settle,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SizeTransition(sizeFactor: animation, alignment: Alignment.topCenter, child: child),
            ),
            child: prayer == null
                ? TimeWheel(
                    key: const ValueKey('custom'),
                    value: TimeOfDay(hour: draft.hour, minute: draft.minute),
                    onChanged: (time) => setState(() => draft = draft.copyWith(hour: time.hour, minute: time.minute)),
                  )
                : Column(
                    key: const ValueKey('prayer'),
                    children: [
                      // prayer choice
                      Row(
                        children: [
                          for (final option in Prayer.values)
                            Expanded(
                              child: PrayerChoice(
                                prayer: option,
                                selected: option == prayer,
                                onTap: () => setState(() => draft = draft.copyWith(prayer: option)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // resulting time
                      if (ringClock != null)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            RollingText(
                              ringClock.digits,
                              style: TextStyle(color: colors.text, fontSize: 64, fontWeight: FontWeight.w200),
                            ),
                            const SizedBox(width: 8),
                            Text(ringClock.period, style: TextStyle(color: colors.dim, fontSize: 22)),
                          ],
                        ),
                      Text(
                        strings.beforePrayer(prayer, draft.minutesBefore),
                        style: TextStyle(color: colors.gold, fontSize: 15),
                      ),
                      const SizedBox(height: 18),

                      // minutes before
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(strings.ringBefore, style: TextStyle(color: colors.text, fontSize: 16)),
                                ),
                                Text(
                                  strings.minutes(draft.minutesBefore),
                                  style: TextStyle(color: colors.gold, fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            AppSlider(
                              value: draft.minutesBefore.toDouble(),
                              max: 60,
                              divisions: 60,
                              label: strings.minutes(draft.minutesBefore),
                              onChanged: (value) =>
                                  setState(() => draft = draft.copyWith(minutesBefore: value.round())),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),

          // repeat days
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(strings.repeat, style: TextStyle(color: colors.text, fontSize: 16)),
                    ),
                    Text(strings.days(draft.days), style: TextStyle(color: colors.dim, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final day in Strings.weekOrder)
                      DayDot(
                        text: strings.weekdayShort(day),
                        name: strings.weekday(day),
                        selected: draft.days.contains(day),
                        onTap: () => setState(() {
                          final days = {...draft.days};
                          if (!days.remove(day)) days.add(day);
                          draft = draft.copyWith(days: days);
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // label, sound, vibration, challenge
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                AppRow(
                  title: strings.label,
                  trailing: SizedBox(
                    width: 190,
                    child: switch (uiStyle) {
                      UiStyle.ios || UiStyle.macos => CupertinoTextField.borderless(
                        controller: label,
                        placeholder: strings.alarmTitle(draft.copyWith(label: '')),
                        textAlign: TextAlign.end,
                        style: TextStyle(color: colors.text),
                        inputFormatters: [WesternDigitsFormatter()],
                      ),
                      UiStyle.android => TextField(
                        controller: label,
                        textAlign: TextAlign.end,
                        inputFormatters: [WesternDigitsFormatter()],
                        decoration: InputDecoration.collapsed(hintText: strings.alarmTitle(draft.copyWith(label: ''))),
                      ),
                      UiStyle.windows => fluent.TextBox(
                        controller: label,
                        placeholder: strings.alarmTitle(draft.copyWith(label: '')),
                        inputFormatters: [WesternDigitsFormatter()],
                      ),
                    },
                  ),
                ),
                const RowDivider(),
                AppRow(
                  title: strings.sound,
                  onTap: chooseSound,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 170),
                        child: Text(
                          sound.name(strings.language),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.dim, fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 4),
                      ForwardArrow(size: 16),
                    ],
                  ),
                ),
                if (Platform.isAndroid) ...[
                  const RowDivider(),
                  AppRow(
                    title: strings.vibrate,
                    trailing: AppSwitch(
                      value: draft.vibrate,
                      label: strings.vibrate,
                      onChanged: (value) => setState(() => draft = draft.copyWith(vibrate: value)),
                    ),
                  ),
                ],
                const RowDivider(),
                AppRow(
                  title: strings.challenge,
                  subtitle: Platform.isIOS ? strings.challengeHintIos : strings.challengeHint,
                  trailing: AppSwitch(
                    value: draft.challenge,
                    label: strings.challenge,
                    onChanged: (value) => setState(() => draft = draft.copyWith(challenge: value)),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 4),
                    child: QuietButton(label: strings.tryIt, onPressed: tryRinging),
                  ),
                ),
              ],
            ),
          ),

          // delete
          if (!isNew) ...[
            const SizedBox(height: 22),
            Center(
              child: QuietButton(label: strings.deleteAlarm, color: colors.danger, onPressed: delete),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> save() async {
    final ready = draft.copyWith(label: label.text.trim(), enabled: true);
    await app.alarms.save(ready);
    if (mounted) Navigator.pop(context, ready);
  }

  Future<void> chooseSound() async {
    final chosen = await openPanel<String>(context, builder: (context) => SoundsScreen(selectedId: draft.soundId));
    await app.sounds.stopPreview();
    if (chosen != null) setState(() => draft = draft.copyWith(soundId: chosen));
  }

  void tryRinging() {
    final strings = Strings.of(context);
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 500),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, _) => FadeTransition(
          opacity: animation,
          child: RingingScreen(
            title: strings.alarmTitle(draft),
            body: strings.alarmSubtitle(draft),
            challenge: draft.challenge,
            onStop: () => Navigator.pop(context),
          ),
        ),
      ),
    );
  }

  Future<void> delete() async {
    final strings = Strings.of(context);
    if (!await confirm(context, title: '${strings.deleteAlarm}؟', action: strings.delete)) return;
    await app.alarms.remove(widget.alarm);
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    label.dispose();
    super.dispose();
  }
}

/// One prayer in the row of choices, with its time today.
class PrayerChoice extends StatelessWidget {
  const PrayerChoice({super.key, required this.prayer, required this.selected, required this.onTap});

  final Prayer prayer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final time = app.times.timesFor(app.times.now())[prayer];
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: strings.prayer(prayer),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: settle,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? colors.gold : colors.card,
          borderRadius: BorderRadius.circular(isDesktopUi ? 10 : 18),
          border: Border.all(color: selected ? colors.gold : colors.cardLine),
        ),
        child: Column(
          children: [
            Icon(AppIcons.prayer(prayer), size: 20, color: selected ? colors.onGold : colors.gold),
            const SizedBox(height: 6),
            Text(
              strings.prayer(prayer),
              maxLines: 1,
              style: TextStyle(
                color: selected ? colors.onGold : colors.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              ClockText(time, strings).digits,
              style: TextStyle(color: selected ? colors.onGold.withValues(alpha: .75) : colors.dim, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class DayDot extends StatelessWidget {
  const DayDot({super.key, required this.text, required this.name, required this.selected, required this.onTap});

  final String text;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Pressable(
      onTap: onTap,
      scale: .88,
      selected: selected,
      semanticLabel: name,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: settle,
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? colors.gold : Colors.transparent,
          border: Border.all(color: selected ? colors.gold : colors.cardLine, width: 1.2),
        ),
        child: Text(
          text,
          style: TextStyle(color: selected ? colors.onGold : colors.text, fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
