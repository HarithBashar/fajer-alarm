import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/prayer.dart';
import '../services/app_services.dart';
import '../services/hijri.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page_frame.dart';
import 'calendar_screen.dart';

/// Marks today's prayers and grows the week's prayer tree.
class PrayersScreen extends StatelessWidget {
  const PrayersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final log = app.prayerLog;
    return ListenableBuilder(
      listenable: Listenable.merge([log, app.settings]),
      builder: (context, _) {
        final now = app.times.now();
        final calendarDay = DateTime(now.year, now.month, now.day);
        // Until Fajr, the night still belongs to the day before, whose Isha
        // may just have been prayed.
        final beforeFajr = now.hour * 60 + now.minute < app.times.timesFor(calendarDay)[Prayer.fajr];
        final today = beforeFajr ? calendarDay.subtract(const Duration(days: 1)) : calendarDay;
        final times = app.times.timesFor(today);
        final passed = beforeFajr ? 24 * 60 : now.hour * 60 + now.minute;
        final saturday = today.subtract(Duration(days: (today.weekday + 1) % 7));
        final week = [for (var i = 0; i < 7; i++) DateTime(saturday.year, saturday.month, saturday.day + i)];
        final weekTotal = week.fold(0, (sum, day) => sum + log.on(day).length);
        return PageFrame(
          title: strings.prayers,
          children: [
            // today
            Reveal(
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    AppRow(
                      title: strings.today,
                      subtitle:
                          '${strings.date(today)}\n${strings.hijriDate(Hijri(app.settings.hijriOffset).of(today))}',
                    ),
                    for (final prayer in Prayer.values) ...[
                      const RowDivider(),
                      PrayerCheckRow(
                        prayer: prayer,
                        time: ClockText(times[prayer], strings).toString(),
                        done: log.on(today).contains(prayer),
                        due: passed >= times[prayer],
                        onTap: () => log.toggle(today, prayer),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // calendar and the coming days
            const SizedBox(height: 14),
            Reveal(
              index: 1,
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: AppRow(
                  leading: Icon(AppIcons.calendar, color: colors.gold, size: 22),
                  title: strings.calendar,
                  subtitle: strings.calendarHint,
                  trailing: const ForwardArrow(),
                  onTap: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CalendarScreen())),
                ),
              ),
            ),

            // tree
            SectionTitle(strings.thisWeek),
            Reveal(
              index: 1,
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                child: Column(
                  children: [
                    PrayerTree(week: [for (final day in week) log.on(day)], today: week.indexOf(today)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (final day in week)
                          Expanded(
                            child: Text(
                              strings.weekdayShort(day.weekday),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: day == today ? colors.gold : colors.dim,
                                fontSize: 11,
                                fontWeight: day == today ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      strings.treeHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.dim, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // numbers
            Reveal(
              index: 2,
              child: Row(
                children: [
                  Expanded(
                    child: StatTile(icon: AppIcons.flame, value: '${log.streak(today)}', label: strings.streak),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(icon: AppIcons.star, value: '${log.bestStreak}', label: strings.best),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(icon: AppIcons.prayers, value: '$weekTotal/35', label: strings.weekTotal),
                  ),
                ],
              ),
            ),

            // per prayer
            SectionTitle(strings.commitment),
            Reveal(
              index: 3,
              child: AppCard(
                child: Column(
                  children: [
                    for (final prayer in Prayer.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: RateBar(label: strings.prayer(prayer), rate: log.rate(prayer, today)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class PrayerCheckRow extends StatelessWidget {
  const PrayerCheckRow({
    super.key,
    required this.prayer,
    required this.time,
    required this.done,
    required this.due,
    required this.onTap,
  });

  final Prayer prayer;
  final String time;
  final bool done;
  final bool due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    return Semantics(
      checked: done,
      enabled: due,
      child: AppRow(
        onTap: due || done ? onTap : null,
        leading: Icon(AppIcons.prayer(prayer), color: colors.gold, size: 22),
        title: strings.prayer(prayer),
        subtitle: due ? time : '$time · ${strings.notYet}',
        trailing: AnimatedContainer(
          duration: const Duration(milliseconds: 380),
          curve: settle,
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? colors.green : Colors.transparent,
            border: Border.all(color: done ? colors.green : colors.dim.withValues(alpha: due ? .6 : .25), width: 1.6),
          ),
          child: AnimatedScale(
            scale: done ? 1 : 0,
            duration: const Duration(milliseconds: 420),
            curve: Curves.elasticOut,
            child: const Icon(Icons.check_rounded, size: 19, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        children: [
          Icon(icon, color: colors.gold, size: 22),
          const SizedBox(height: 6),
          RollingText(
            value,
            style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w600),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.dim, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class RateBar extends StatelessWidget {
  const RateBar({super.key, required this.label, required this.rate});

  final String label;
  final double rate;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        SizedBox(
          width: 70,
          child: Text(label, style: TextStyle(color: colors.text, fontSize: 14)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 10,
              color: colors.text.withValues(alpha: .08),
              alignment: AlignmentDirectional.centerStart,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: rate),
                duration: const Duration(milliseconds: 1100),
                curve: settle,
                builder: (context, value, _) => FractionallySizedBox(
                  widthFactor: value,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: LinearGradient(colors: [colors.green, colors.gold]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            '${(rate * 100).round()}%',
            textAlign: TextAlign.end,
            style: TextStyle(color: colors.dim, fontSize: 13, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }
}

/// Seven branches, one per day, each with a leaf for every prayer. The trunk
/// grows in when the page opens, and every new leaf unfolds on its own.
class PrayerTree extends StatefulWidget {
  const PrayerTree({super.key, required this.week, required this.today});

  final List<Set<Prayer>> week;
  final int today;

  @override
  State<PrayerTree> createState() => _PrayerTreeState();
}

class _PrayerTreeState extends State<PrayerTree> with TickerProviderStateMixin {
  late final AnimationController grow;
  late final AnimationController leaves;
  List<double> from = List.filled(35, 0);
  List<double> to = List.filled(35, 0);

  @override
  void initState() {
    super.initState();
    grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
    leaves = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    to = targets();
    leaves.forward();
  }

  @override
  void didUpdateWidget(PrayerTree oldWidget) {
    super.didUpdateWidget(oldWidget);
    from = current();
    to = targets();
    leaves.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = Strings.of(context);
    final total = widget.week.fold(0, (sum, day) => sum + day.length);
    return Semantics(
      label: '${strings.thisWeek}: $total/35',
      child: SizedBox(
        height: 260,
        width: double.infinity,
        child: CustomPaint(
          painter: TreePainter(
            grow: CurvedAnimation(parent: grow, curve: Curves.easeOutCubic),
            leaves: leaves,
            values: current,
            full: [for (final day in widget.week) day.length == 5],
            today: widget.today,
            colors: colors,
          ),
        ),
      ),
    );
  }

  List<double> targets() => [
    for (final day in widget.week)
      for (final prayer in Prayer.values) day.contains(prayer) ? 1.0 : 0.0,
  ];

  List<double> current() {
    final t = Curves.elasticOut.transform(leaves.value);
    return [for (var i = 0; i < 35; i++) from[i] + (to[i] - from[i]) * t];
  }

  @override
  void dispose() {
    grow.dispose();
    leaves.dispose();
    super.dispose();
  }
}

class TreePainter extends CustomPainter {
  TreePainter({
    required this.grow,
    required this.leaves,
    required this.values,
    required this.full,
    required this.today,
    required this.colors,
  }) : super(repaint: Listenable.merge([grow, leaves]));

  final Animation<double> grow;
  final Animation<double> leaves;
  final List<double> Function() values;
  final List<bool> full;
  final int today;
  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final g = grow.value;
    final leafValues = values();
    final base = Offset(size.width / 2, size.height - 4);
    final top = Offset(size.width / 2, size.height * .08);
    final wood = Paint()
      ..color = colors.isDark ? const Color(0xFFB08A5A) : const Color(0xFF7A5634)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // ground
    canvas.drawOval(
      Rect.fromCenter(center: base, width: size.width * .5 * g, height: 10),
      Paint()..color = colors.green.withValues(alpha: .18),
    );

    // trunk
    final trunkEnd = Offset.lerp(base, top, g)!;
    canvas.drawLine(base, trunkEnd, wood..strokeWidth = 9);

    // branches: Saturday at the bottom, alternating sides
    for (var day = 0; day < 7; day++) {
      final along = .2 + day * .11;
      final start = Offset.lerp(base, top, along)!;
      final local = ((g - along * .8) / .35).clamp(0.0, 1.0);
      if (local == 0) continue;
      final side = day.isEven ? -1.0 : 1.0;
      final reach = size.width * (.36 - day * .025);
      final end = start + Offset(side * reach, -34 - day * 2.0) * local;
      final control = start + Offset(side * reach * .45, 6) * local;
      final branch = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
      canvas.drawPath(branch, wood..strokeWidth = day == today ? 4.5 : 3.5);
      final metric = branch.computeMetrics().first;

      // leaves
      for (var i = 0; i < 5; i++) {
        final value = leafValues[day * 5 + i] * local;
        final tangent = metric.getTangentForOffset(metric.length * (.3 + i * .16))!;
        final up = i.isEven ? -1.0 : 1.0;
        final angle = tangent.angle + up * pi / 3.2;
        final center = tangent.position + Offset.fromDirection(-angle, 9);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-angle);
        if (value <= .02) {
          canvas.drawCircle(Offset.zero, 2.2, Paint()..color = colors.dim.withValues(alpha: .35));
        } else {
          final leaf = Path()
            ..moveTo(-10 * value, 0)
            ..quadraticBezierTo(0, -7 * value, 10 * value, 0)
            ..quadraticBezierTo(0, 7 * value, -10 * value, 0);
          canvas.drawPath(
            leaf,
            Paint()
              ..color = Color.lerp(colors.green, const Color(0xFFA8DB7A), i / 5)!.withValues(alpha: value.clamp(0, 1)),
          );
        }
        canvas.restore();
      }

      // blossom for a complete day
      if (full[day]) {
        final bloom = (leaves.value * 1.4 - .3).clamp(0.0, 1.0) * local;
        for (var k = 0; k < 6; k++) {
          canvas.drawCircle(
            end + Offset.fromDirection(k * pi / 3, 5 * bloom),
            4 * bloom,
            Paint()..color = const Color(0xFFF6C1D1),
          );
        }
        canvas.drawCircle(end, 3 * bloom, Paint()..color = colors.gold);
      }
    }
  }

  @override
  bool shouldRepaint(TreePainter oldDelegate) => true;
}
