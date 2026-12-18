import 'package:fajer_alarm/models/alarm.dart';
import 'package:fajer_alarm/models/prayer.dart';
import 'package:fajer_alarm/services/alarm_planner.dart';
import 'package:fajer_alarm/services/digits.dart';
import 'package:fajer_alarm/services/prayer_times_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PrayerTimesService times;
  late AlarmPlanner planner;

  setUpAll(() async {
    tz_data.initializeTimeZones();
    times = await PrayerTimesService.load('mosul');
    planner = AlarmPlanner(times);
  });

  test('every day of a leap year has times', () {
    for (var day = DateTime.utc(2028); day.year == 2028; day = day.add(const Duration(days: 1))) {
      expect(() => times.timesFor(day), returnsNormally);
    }
  });

  test('Mosul times match the source tables', () {
    final june15 = times.timesFor(DateTime(2031, 6, 15));
    expect(june15[Prayer.fajr], 2 * 60 + 55);
    expect(june15[Prayer.isha], 20 * 60 + 57);
    final jan1 = times.timesFor(DateTime(2027, 1, 1));
    expect(jan1[Prayer.asr], 14 * 60 + 45);
  });

  test('Duhok has its own times for every day, and they differ from Mosul', () async {
    final duhok = await PrayerTimesService.load('duhok');
    for (var day = DateTime.utc(2028); day.year == 2028; day = day.add(const Duration(days: 1))) {
      expect(() => duhok.timesFor(day), returnsNormally);
    }
    final june15 = duhok.timesFor(DateTime(2031, 6, 15));
    expect(june15[Prayer.fajr], 2 * 60 + 52);
    expect(june15[Prayer.isha], 20 * 60 + 59);
    expect(june15[Prayer.fajr], isNot(times.timesFor(DateTime(2031, 6, 15))[Prayer.fajr]));
  });

  test('a Fajr alarm rings ten minutes before Fajr in Baghdad time', () {
    const alarm = Alarm(id: 1, prayer: Prayer.fajr);
    final from = tz.TZDateTime(times.location, 2027, 3, 10, 12);
    final next = planner.next(alarm, from: from)!;
    final local = tz.TZDateTime.from(next, times.location);
    expect([local.day, local.hour, local.minute], [11, 4, 47]);
  });

  test('repeat days are respected', () {
    // 2027-03-12 is a Friday.
    const alarm = Alarm(id: 1, prayer: Prayer.fajr, days: {DateTime.friday});
    final from = tz.TZDateTime(times.location, 2027, 3, 10, 12);
    final next = tz.TZDateTime.from(planner.next(alarm, from: from)!, times.location);
    expect(next.day, 12);
  });

  test('a one-time alarm rings once and then ends', () {
    final at = DateTime(2027, 5, 1, 6).millisecondsSinceEpoch;
    final alarm = Alarm(id: 2, days: const {}, onceAt: at);
    expect(planner.next(alarm, from: DateTime(2027, 4, 30)), isNotNull);
    expect(planner.next(alarm, from: DateTime(2027, 5, 2)), isNull);
  });

  test('the plan is sorted and skips disabled alarms', () {
    final alarms = [
      const Alarm(id: 1, prayer: Prayer.isha),
      const Alarm(id: 2, prayer: Prayer.fajr),
      const Alarm(id: 3, prayer: Prayer.asr, enabled: false),
    ];
    final plan = planner.plan(alarms, from: DateTime(2027, 1, 1), days: 3);
    expect(plan.length, 6);
    expect(plan.every((o) => o.alarm.id != 3), isTrue);
    for (var i = 1; i < plan.length; i++) {
      expect(plan[i].at.isAfter(plan[i - 1].at), isTrue);
    }
  });

  test('Arabic-Indic and Persian digits become Western digits', () {
    expect(toWesternDigits('٠١٢٣٤٥٦٧٨٩ ۰۱۲۳۴۵۶۷۸۹ abc'), '0123456789 0123456789 abc');
  });
}
