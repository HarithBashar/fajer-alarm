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

/// The Hijri month as a calendar, the times of the chosen day, and a table of
/// the coming week.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime today;
  late DateTime selected;
  late int year;
  late int month;

  /// 1 when moving to a later month, -1 to an earlier one, for the slide.
  int direction = 1;

  @override
  void initState() {
    super.initState();
    final now = app.times.now();
    today = DateTime(now.year, now.month, now.day);
    selected = today;
    final date = Hijri(app.settings.hijriOffset).of(today);
    year = date.year;
    month = date.month;
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final hijri = Hijri(app.settings.hijriOffset);
    final first = hijri.gregorian(HijriDate(year, month, 1));
    final length = hijri.monthLength(year, month);
    final last = DateTime(first.year, first.month, first.day + length - 1);
    // The week starts on Saturday.
    final blanks = (first.weekday + 1) % 7;
    final times = app.times.timesFor(selected);
    final week = [for (var i = 0; i < 7; i++) DateTime(today.year, today.month, today.day + i)];
    return Scaffold(
      backgroundColor: colors.sky.first,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors.sky),
        ),
        child: PageFrame(
          title: strings.calendar,
          canGoBack: true,
          children: [
            // month
            Reveal(
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 14),
                child: Column(
                  children: [
                    // month title and arrows
                    Row(
                      children: [
                        AppIconButton(
                          icon: Directionality.of(context) == TextDirection.rtl
                              ? AppIcons.chevronRight
                              : AppIcons.chevronLeft,
                          label: strings.previousMonth,
                          onPressed: () => moveMonth(-1),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Text(
                                  strings.hijriMonthTitle(year, month),
                                  key: ValueKey('$year-$month'),
                                  style: TextStyle(color: colors.text, fontSize: 19, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                first.month == last.month
                                    ? '${strings.month(first.month)} ${first.year}'
                                    : '${strings.month(first.month)} – ${strings.month(last.month)} ${last.year}',
                                style: TextStyle(color: colors.dim, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        AppIconButton(
                          icon: Directionality.of(context) == TextDirection.rtl
                              ? AppIcons.chevronLeft
                              : AppIcons.chevronRight,
                          label: strings.nextMonth,
                          onPressed: () => moveMonth(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // weekday names, Saturday first
                    Row(
                      children: [
                        for (final day in Strings.weekOrder)
                          Expanded(
                            child: Text(
                              strings.weekdayShort(day),
                              textAlign: TextAlign.center,
                              style: TextStyle(color: colors.dim, fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // days
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: settle,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) {
                        final incoming = child.key == ValueKey('$year-$month');
                        final from = (incoming ? direction : -direction) * .18;
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(begin: Offset(from, 0), end: Offset.zero).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      layoutBuilder: (current, previous) =>
                          Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                      child: GridView.count(
                        key: ValueKey('$year-$month'),
                        crossAxisCount: 7,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: .86,
                        children: [
                          for (var i = 0; i < blanks; i++) const SizedBox(),
                          for (var d = 1; d <= length; d++)
                            () {
                              final day = DateTime(first.year, first.month, first.day + d - 1);
                              return DayCell(
                                hijriDay: d,
                                gregorianDay: day.day,
                                isToday: day == today,
                                isSelected: day == selected,
                                isWhite: HijriDate(year, month, d).isWhiteDay,
                                onTap: () => setState(() => selected = day),
                              );
                            }(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // the chosen day
            const SizedBox(height: 14),
            Reveal(
              index: 1,
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: settle,
                  child: Column(
                    children: [
                      AppRow(
                        leading: Icon(AppIcons.calendar, color: colors.gold, size: 22),
                        title: strings.date(selected),
                        subtitle: [
                          strings.hijriDate(hijri.of(selected)),
                          if (hijri.of(selected).isWhiteDay) strings.whiteDaysNote,
                        ].join(' · '),
                        trailing: selected == today
                            ? null
                            : QuietButton(label: strings.backToToday, onPressed: showToday),
                      ),
                      for (final (name, icon, minutes) in [
                        (strings.prayer(Prayer.fajr), AppIcons.prayer(Prayer.fajr), times[Prayer.fajr]),
                        (strings.sunrise, AppIcons.sunrise, times.sunrise),
                        for (final prayer in Prayer.values.skip(1))
                          (strings.prayer(prayer), AppIcons.prayer(prayer), times[prayer]),
                      ]) ...[
                        const RowDivider(),
                        AppRow(
                          leading: Icon(icon, color: colors.gold, size: 20),
                          title: name,
                          trailing: Text(
                            ClockText(minutes, strings).toString(),
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 16,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // the coming week
            SectionTitle(strings.comingDays),
            Reveal(
              index: 2,
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                child: Column(
                  children: [
                    // heading
                    Row(
                      children: [
                        const SizedBox(width: 56),
                        for (final prayer in Prayer.values)
                          Expanded(
                            child: Text(
                              strings.prayer(prayer),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: TextStyle(color: colors.gold, fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // one row a day
                    for (final day in week)
                      Pressable(
                        scale: .98,
                        onTap: () => showDay(day),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.only(top: 3),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: day == selected ? colors.gold.withValues(alpha: .16) : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 56,
                                child: Column(
                                  children: [
                                    Text(
                                      day == today ? strings.today : strings.weekdayShort(day.weekday),
                                      style: TextStyle(color: colors.text, fontSize: 12.5, fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      '${hijri.of(day).day} · ${day.day}',
                                      style: TextStyle(color: colors.dim, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              for (final prayer in Prayer.values)
                                Expanded(
                                  child: Text(
                                    ClockText(app.times.timesFor(day)[prayer], strings).digits,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: colors.text,
                                      fontSize: 13.5,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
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
          ],
        ),
      ),
    );
  }

  void moveMonth(int step) {
    setState(() {
      direction = step;
      month += step;
      if (month > 12) {
        month = 1;
        year++;
      }
      if (month < 1) {
        month = 12;
        year--;
      }
    });
  }

  void showDay(DateTime day) {
    final date = Hijri(app.settings.hijriOffset).of(day);
    setState(() {
      direction = date.year * 12 + date.month >= year * 12 + month ? 1 : -1;
      selected = day;
      year = date.year;
      month = date.month;
    });
  }

  void showToday() => showDay(today);
}

/// One day of the month: the Hijri day large, the Gregorian day under it.
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.hijriDay,
    required this.gregorianDay,
    required this.isToday,
    required this.isSelected,
    required this.isWhite,
    required this.onTap,
  });

  final int hijriDay;
  final int gregorianDay;
  final bool isToday;
  final bool isSelected;
  final bool isWhite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Pressable(
      onTap: onTap,
      scale: .9,
      selected: isSelected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: settle,
        margin: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: isSelected ? colors.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isToday && !isSelected ? colors.gold : Colors.transparent, width: 1.4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$hijriDay',
              style: TextStyle(
                color: isSelected ? colors.onGold : colors.text,
                fontSize: 17,
                fontWeight: isToday || isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            Text(
              '$gregorianDay',
              style: TextStyle(color: isSelected ? colors.onGold.withValues(alpha: .75) : colors.dim, fontSize: 10.5),
            ),
            // a small moon for the white days
            Container(
              width: 4,
              height: 4,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isWhite ? (isSelected ? colors.onGold : colors.green) : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
