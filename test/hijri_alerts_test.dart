import 'dart:io';

import 'package:fajer_alarm/l10n/strings.dart';
import 'package:fajer_alarm/models/prayer.dart';
import 'package:fajer_alarm/services/hijri.dart';
import 'package:fajer_alarm/services/json_store.dart';
import 'package:fajer_alarm/services/prayer_alerts.dart';
import 'package:fajer_alarm/services/prayer_times_service.dart';
import 'package:fajer_alarm/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PrayerTimesService times;
  late SettingsService settings;
  late PrayerAlerts alerts;
  const strings = Strings('ar');

  setUpAll(() async {
    tz_data.initializeTimeZones();
    times = await PrayerTimesService.load('mosul');
  });

  setUp(() {
    settings = SettingsService(JsonStore(Directory.systemTemp));
    alerts = PrayerAlerts(settings: settings, times: times);
  });

  test('Umm al-Qura dates, and the local adjustment', () {
    expect(const Hijri(0).of(DateTime(2026, 2, 18)), const HijriDate(1447, 9, 1));
    expect(const Hijri(-1).of(DateTime(2026, 2, 19)), const HijriDate(1447, 9, 1));
    for (final offset in [-2, 0, 1]) {
      final hijri = Hijri(offset);
      for (var day = DateTime(2026); day.year == 2026; day = DateTime(day.year, day.month, day.day + 1)) {
        expect(hijri.gregorian(hijri.of(day)), day);
      }
    }
  });

  test('white days skip the 13th of Dhu al-Hijjah, and Eid is never fasted', () {
    expect(const HijriDate(1448, 7, 13).isWhiteDay, isTrue);
    expect(const HijriDate(1448, 12, 13).isWhiteDay, isFalse);
    expect(const HijriDate(1448, 12, 14).isWhiteDay, isTrue);
    expect(const HijriDate(1448, 10, 1).isFastForbidden, isTrue);
    expect(const HijriDate(1448, 12, 10).isFastForbidden, isTrue);
    expect(const HijriDate(1448, 12, 14).isFastForbidden, isFalse);
  });

  test('the takbir is planned at each chosen prayer', () {
    settings.adhan = true;
    settings.adhanPrayers = {Prayer.fajr, Prayer.maghrib};
    final day = DateTime(2027, 1, 1);
    final plan = alerts.plan(day, strings, days: 1);
    expect(plan.map((a) => a.kind), everyElement('adhan'));
    expect(plan.map((a) => a.at), [times.timeOf(Prayer.fajr, day), times.timeOf(Prayer.maghrib, day)]);
  });

  test('Duha falls between sunrise and Dhuhr, the night prayer in the last third', () {
    settings.sunnah = {'duha', 'qiyam'};
    final day = DateTime(2027, 1, 1);
    final today = times.timesFor(day);
    final plan = alerts.plan(day, strings, days: 1);
    final duha = plan.firstWhere((a) => a.kind == 'duha').at;
    expect(duha.hour * 60 + duha.minute, today.sunrise + (today[Prayer.dhuhr] - today.sunrise) ~/ 2);
    final qiyam = plan.firstWhere((a) => a.kind == 'qiyam' && a.at.day == 2).at;
    final fajr = times.timeOf(Prayer.fajr, DateTime(2027, 1, 2));
    final maghrib = times.timeOf(Prayer.maghrib, day);
    expect(fajr.difference(qiyam).inMinutes, closeTo(fajr.difference(maghrib).inMinutes / 3, 1));
  });

  test('fast reminders come the night before, never for Ramadan or Eid', () {
    settings.sunnah = {'mondayThursday', 'whiteDays'};
    // Sunday 3 January 2027, the night before a Monday.
    final sunday = alerts.plan(DateTime(2027, 1, 3), strings, days: 1).where((a) => a.kind == 'fast').toList();
    expect(sunday, hasLength(1));
    expect(sunday.single.at.day, 3);
    expect(sunday.single.title, contains('الاثنين'));
    // Ramadan 1448 starts around 8 February 2027: no sunnah fast reminders in it.
    final hijri = const Hijri(0);
    final ramadan = hijri.gregorian(const HijriDate(1448, 9, 10));
    final inRamadan = alerts.plan(ramadan, strings, days: 7).where((a) => a.kind == 'fast');
    expect(inRamadan, isEmpty);
  });
}
