import 'package:hijri/hijri_calendar.dart';

/// A day of the Hijri calendar.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  /// The white days, 13 to 15, whose fast is a sunnah. The 13th of Dhu
  /// al-Hijjah is left out: it is a day of Tashreeq, when fasting is not allowed.
  bool get isWhiteDay => day >= 13 && day <= 15 && !(month == 12 && day == 13);

  /// Days of Eid and Tashreeq, when no voluntary fast is kept.
  bool get isFastForbidden => (month == 10 && day == 1) || (month == 12 && day >= 10 && day <= 13);

  @override
  bool operator ==(Object other) =>
      other is HijriDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year-$month-$day';
}

/// The Umm al-Qura calendar, moved by [offset] days because Iraq starts its
/// months by sighting the moon, which can differ by a day or two.
class Hijri {
  const Hijri(this.offset);

  final int offset;

  HijriDate of(DateTime day) {
    final shifted = DateTime(day.year, day.month, day.day + offset);
    final value = HijriCalendar.fromDate(shifted);
    return HijriDate(value.hYear, value.hMonth, value.hDay);
  }

  /// The Gregorian day on which the Hijri [date] falls.
  DateTime gregorian(HijriDate date) {
    final value = HijriCalendar().hijriToGregorian(date.year, date.month, date.day);
    return DateTime(value.year, value.month, value.day - offset);
  }

  int monthLength(int year, int month) => HijriCalendar().getDaysInMonth(year, month);
}
