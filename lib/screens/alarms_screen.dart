import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/alarm.dart';
import '../models/prayer.dart';
import '../services/app_services.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page_frame.dart';
import '../widgets/sky.dart';
import 'alarm_edit_screen.dart';

class AlarmsScreen extends StatefulWidget {
  const AlarmsScreen({super.key});

  @override
  State<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends State<AlarmsScreen> with WidgetsBindingObserver {
  Map<String, bool> permissions = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadPermissions();
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final missing = permissions.entries.where((e) => !e.value).map((e) => e.key).toList();
    return ListenableBuilder(
      listenable: app.alarms,
      builder: (context, _) => PageFrame(
        title: strings.alarms,
        action: AppIconButton(icon: AppIcons.add, label: strings.newAlarm, onPressed: () => edit(null)),
        children: [
          // permissions
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: settle,
            child: missing.isEmpty || !app.alarms.alarms.any((a) => a.enabled)
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppRow(
                            leading: Icon(AppIcons.warning, color: colors.gold),
                            title: strings.permissionsTitle,
                            subtitle: strings.permissionsBody,
                          ),
                          for (final name in missing) ...[
                            const RowDivider(),
                            AppRow(
                              title: strings.permission(name),
                              trailing: QuietButton(label: strings.allow, onPressed: () => request(name)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
          ),

          // next prayer
          const Reveal(child: NextPrayerCard()),
          const SizedBox(height: 10),

          // today's prayer times
          Reveal(
            index: 1,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: ListenableBuilder(
                listenable: app.alarms,
                builder: (context, _) {
                  final now = app.times.now();
                  final today = app.times.timesFor(now);
                  final next = app.times.next(now).prayer;
                  return Row(
                    children: [
                      for (final prayer in Prayer.values)
                        Expanded(
                          child: Semantics(
                            selected: prayer == next,
                            child: Column(
                              children: [
                                Icon(
                                  AppIcons.prayer(prayer),
                                  size: 18,
                                  color: prayer == next ? colors.gold : colors.dim,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  strings.prayer(prayer),
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: prayer == next ? colors.gold : colors.dim,
                                    fontSize: 12,
                                    fontWeight: prayer == next ? FontWeight.w700 : FontWeight.w400,
                                  ),
                                ),
                                Text(
                                  ClockText(today[prayer], strings).digits,
                                  style: TextStyle(
                                    color: colors.text,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 4),

          // alarm list
          if (app.alarms.alarms.isEmpty)
            Reveal(
              index: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    Icon(AppIcons.alarms, size: 46, color: colors.dim.withValues(alpha: .6)),
                    const SizedBox(height: 14),
                    Text(
                      strings.noAlarms,
                      style: TextStyle(color: colors.text, fontSize: 19, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      strings.noAlarmsHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.dim),
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(label: strings.newAlarm, icon: AppIcons.add, onPressed: () => edit(null)),
                  ],
                ),
              ),
            ),
          for (final (i, alarm) in app.alarms.alarms.indexed)
            Reveal(
              key: ValueKey(alarm.id),
              index: i + 2,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: AlarmTile(
                  alarm: alarm,
                  onTap: () => edit(alarm),
                  onToggle: (value) => toggle(alarm, value),
                  onDelete: () => app.alarms.remove(alarm),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) loadPermissions();
  }

  Future<void> loadPermissions() async {
    final result = await app.native.permissions();
    if (mounted) setState(() => permissions = result);
  }

  Future<void> edit(Alarm? alarm) async {
    final saved = await openPanel<Alarm>(
      context,
      builder: (context) => AlarmEditScreen(
        alarm: alarm ?? Alarm(id: app.alarms.newId, prayer: Prayer.fajr),
      ),
    );
    if (saved != null) await askForPermissions();
  }

  Future<void> toggle(Alarm alarm, bool enabled) async {
    await app.alarms.setEnabled(alarm, enabled);
    if (enabled) await askForPermissions();
  }

  /// Opens the system prompts that can be answered in place. The others need
  /// a trip to Settings, so they stay in the card above.
  Future<void> askForPermissions() async {
    await loadPermissions();
    for (final name in ['alarm', 'notifications']) {
      if (permissions[name] == false) await app.native.requestPermission(name);
    }
    await loadPermissions();
    await app.alarms.reschedule();
  }

  Future<void> request(String name) async {
    await app.native.requestPermission(name);
    await loadPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// The sky over the city with the next prayer and today's times.
class NextPrayerCard extends StatefulWidget {
  const NextPrayerCard({super.key});

  @override
  State<NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends State<NextPrayerCard> with TickerProviderStateMixin {
  late final AnimationController entry;
  late final AnimationController twinkle;
  late Timer timer;

  @override
  void initState() {
    super.initState();
    entry = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..forward();
    twinkle = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final times = app.times;
    final now = times.now();
    final today = times.timesFor(now);
    final next = times.next(now);
    final left = next.at.difference(now);
    final minutes = now.hour * 60 + now.minute;
    final clock = ClockText(next.at.hour * 60 + next.at.minute, strings);
    final countdown = [
      left.inHours,
      left.inMinutes % 60,
      left.inSeconds % 60,
    ].map((n) => '$n'.padLeft(2, '0')).join(':');
    if (reduceMotion(context)) {
      entry.value = 1;
      twinkle.stop();
    }
    const white = Colors.white;
    return Semantics(
      container: true,
      label: '${strings.nextPrayer}: ${strings.prayer(next.prayer)} $clock, $countdown ${strings.remaining}',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: AppCard.radius,
        child: CustomPaint(
          painter: SkylinePainter(
            minutes: minutes,
            sunrise: today.sunrise,
            sunset: today[Prayer.maghrib],
            entry: CurvedAnimation(parent: entry, curve: settle),
            twinkle: twinkle,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // date and city
                Text(
                  '${strings.date(now)} · ${times.city.name[strings.language]}',
                  style: TextStyle(color: white.withValues(alpha: .78), fontSize: 13),
                ),
                const SizedBox(height: 18),

                // next prayer and countdown
                Text(
                  '${strings.nextPrayer} · ${strings.prayer(next.prayer)} ${clock.digits} ${clock.period}',
                  style: const TextStyle(color: white, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                RollingText(
                  countdown,
                  style: const TextStyle(color: white, fontSize: 50, fontWeight: FontWeight.w300, height: 1.15),
                ),
                const SizedBox(height: 92),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    timer.cancel();
    entry.dispose();
    twinkle.dispose();
    super.dispose();
  }
}

/// One alarm in the list, laid out like the Clock app.
class AlarmTile extends StatelessWidget {
  const AlarmTile({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  final Alarm alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final planner = app.alarms.planner;
    final next = planner.next(alarm);
    final moment = next ?? planner.timeOnDay(alarm, app.times.now());
    final clock = ClockText(moment.hour * 60 + moment.minute, strings);
    final on = alarm.enabled;
    final tile = AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 14, 14),
      child: Row(
        children: [
          Expanded(
            child: AnimatedOpacity(
              opacity: on ? 1 : .45,
              duration: const Duration(milliseconds: 350),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // time
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          clock.digits,
                          style: TextStyle(color: colors.text, fontSize: 50, fontWeight: FontWeight.w300, height: 1.1),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(clock.period, style: TextStyle(color: colors.text, fontSize: 20)),
                      if (alarm.prayer != null) ...[
                        const SizedBox(width: 10),
                        Icon(AppIcons.prayer(alarm.prayer!), size: 18, color: colors.gold),
                      ],
                    ],
                  ),

                  // label, repeat and countdown
                  Text(
                    '${strings.alarmTitle(alarm)}, ${strings.days(alarm.days)}',
                    style: TextStyle(color: colors.text, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    on && next != null
                        ? strings.ringsIn(next.difference(DateTime.now()))
                        : strings.alarmSubtitle(alarm),
                    style: TextStyle(color: colors.dim, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          AppSwitch(value: on, onChanged: onToggle, label: strings.alarmTitle(alarm)),
        ],
      ),
    );
    return Semantics(
      onLongPressHint: strings.deleteAlarm,
      child: Dismissible(
        key: ValueKey('dismiss${alarm.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          decoration: BoxDecoration(color: colors.danger, borderRadius: AppCard.radius),
          child: Icon(AppIcons.delete, color: Colors.white),
        ),
        child: Pressable(onTap: onTap, scale: .98, child: tile),
      ),
    );
  }
}
