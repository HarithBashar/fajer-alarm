import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings.dart';
import '../models/prayer.dart';
import 'hijri.dart';
import 'prayer_times_service.dart';
import 'settings_service.dart';

/// One notification the app plans: the adhan takbir or a sunnah reminder.
class PlannedAlert {
  const PlannedAlert({required this.kind, required this.at, required this.title, required this.body});

  /// `adhan`, `duha`, `qiyam` or `fast`.
  final String kind;
  final DateTime at;
  final String title;
  final String body;

  bool get isAdhan => kind == 'adhan';
}

/// The adhan takbir at prayer times, and reminders of Duha, the night prayer
/// and the sunnah fasts. Everything is worked out on the device.
class PrayerAlerts {
  PrayerAlerts({required this.settings, required this.times});

  final SettingsService settings;
  final PrayerTimesService times;
  final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();

  /// Made on first use, so planning needs no audio at all.
  AudioPlayer? player;
  Timer? clock;
  final Set<int> played = {};

  static const int firstId = 9100;
  static const int lastId = 9199;
  static String assetOf(String voice) => 'sounds/adhan_haram_$voice.mp3';

  /// iPhone keeps 64 notifications for an app, shared with alarms before
  /// iOS 26, so it is given only the next two days.
  int get days => Platform.isIOS ? 2 : 6;

  /// Computers play the takbir themselves while the app runs in the tray.
  bool get isDesktop => Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  /// Windows and Linux cannot schedule notifications, so the app shows them.
  bool get showsInApp => Platform.isWindows || Platform.isLinux;

  void start() {
    if (isDesktop) clock ??= Timer.periodic(const Duration(seconds: 15), (_) => checkClock());
  }

  Future<void> sync() async {
    if (showsInApp) return;
    final pending = await plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.id >= firstId && request.id <= lastId) await plugin.cancel(id: request.id);
    }
    final strings = Strings(settings.effectiveLanguage);
    final alerts = plan(DateTime.now(), strings);
    for (final (i, alert) in alerts.take(lastId - firstId + 1).indexed) {
      try {
        await plugin.zonedSchedule(
          id: firstId + i,
          title: alert.title,
          body: alert.body,
          payload: alert.kind,
          scheduledDate: tz.TZDateTime.from(alert.at, tz.local),
          notificationDetails: details(alert, strings),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } on Exception {
        // A refused exact alarm should not stop the other reminders.
      }
    }
  }

  /// Everything due from [from] over the coming [days], soonest first.
  List<PlannedAlert> plan(DateTime from, Strings strings, {int? days}) {
    final hijri = Hijri(settings.hijriOffset);
    final start = DateTime(from.year, from.month, from.day);
    final alerts = <PlannedAlert>[];
    DateTime at(DateTime day, int minutes) =>
        times.timeOf(Prayer.fajr, day).add(Duration(minutes: minutes - times.timesFor(day)[Prayer.fajr]));
    // From yesterday, whose night reminders fall after midnight.
    for (var offset = -1; offset < (days ?? this.days); offset++) {
      final day = DateTime(start.year, start.month, start.day + offset);
      final today = times.timesFor(day);
      final next = DateTime(day.year, day.month, day.day + 1);

      // adhan
      if (settings.adhan) {
        for (final prayer in settings.adhanPrayers) {
          alerts.add(
            PlannedAlert(
              kind: 'adhan',
              at: times.timeOf(prayer, day),
              title: strings.adhanNow(prayer),
              body: strings.adhanBody,
            ),
          );
        }
      }

      // duha: halfway between sunrise and Dhuhr
      if (settings.sunnah.contains('duha')) {
        alerts.add(
          PlannedAlert(
            kind: 'duha',
            at: at(day, today.sunrise + (today[Prayer.dhuhr] - today.sunrise) ~/ 2),
            title: strings.sunnahName('duha'),
            body: strings.duhaBody,
          ),
        );
      }

      // the last third of the night, from Maghrib to the next Fajr
      if (settings.sunnah.contains('qiyam')) {
        final night = 24 * 60 - today[Prayer.maghrib] + times.timesFor(next)[Prayer.fajr];
        alerts.add(
          PlannedAlert(
            kind: 'qiyam',
            at: at(day, today[Prayer.maghrib] + night * 2 ~/ 3),
            title: strings.sunnahName('qiyam'),
            body: strings.qiyamBody,
          ),
        );
      }

      // tomorrow's sunnah fast, after tonight's Isha
      final tomorrow = hijri.of(next);
      final reasons = [
        if (settings.sunnah.contains('mondayThursday') && next.weekday == DateTime.monday) strings.fastMonday,
        if (settings.sunnah.contains('mondayThursday') && next.weekday == DateTime.thursday) strings.fastThursday,
        if (settings.sunnah.contains('whiteDays') && tomorrow.isWhiteDay) strings.fastWhiteDay(tomorrow),
      ];
      // Ramadan is fasted anyway, and Eid and Tashreeq are never fasted.
      if (reasons.isNotEmpty && tomorrow.month != 9 && !tomorrow.isFastForbidden) {
        alerts.add(
          PlannedAlert(
            kind: 'fast',
            at: at(day, today[Prayer.isha] + 30),
            title: strings.fastTomorrow(reasons.join(strings.isArabic ? '، ' : ', ')),
            body: strings.fastBody,
          ),
        );
      }
    }
    return alerts.where((a) => a.at.isAfter(from)).toList()..sort((a, b) => a.at.compareTo(b.at));
  }

  NotificationDetails details(PlannedAlert alert, Strings strings) {
    if (alert.isAdhan) {
      return NotificationDetails(
        android: AndroidNotificationDetails(
          // A channel keeps its sound, so each recording has its own.
          'adhan_haram_${settings.adhanVoice}',
          strings.adhanTitle,
          importance: Importance.high,
          priority: Priority.high,
          sound: RawResourceAndroidNotificationSound('adhan_haram_${settings.adhanVoice}'),
          category: AndroidNotificationCategory.reminder,
        ),
        iOS: DarwinNotificationDetails(sound: 'adhan_haram_${settings.adhanVoice}.caf'),
        // The Mac plays it from the app instead, at full length.
        macOS: const DarwinNotificationDetails(presentSound: false),
      );
    }
    return NotificationDetails(
      android: AndroidNotificationDetails('sunnah', strings.sunnahTitle),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
    );
  }

  /// On computers: plays the takbir on time, and shows what Windows and
  /// Linux could not schedule.
  void checkClock() {
    final now = DateTime.now();
    final strings = Strings(settings.effectiveLanguage);
    final due = plan(
      now.subtract(const Duration(seconds: 50)),
      strings,
      days: 1,
    ).where((a) => !a.at.isAfter(now) && played.add(a.at.millisecondsSinceEpoch ^ a.kind.hashCode));
    for (final alert in due) {
      if (alert.isAdhan) playTakbir();
      if (showsInApp) {
        plugin.show(
          id: firstId,
          title: alert.title,
          body: alert.body,
          payload: alert.kind,
          notificationDetails: details(alert, strings),
        );
      }
    }
  }

  Future<void> playTakbir([String? voice]) async {
    final current = player ??= AudioPlayer();
    await current.stop();
    await current.play(AssetSource(assetOf(voice ?? settings.adhanVoice)));
  }

  void dispose() {
    clock?.cancel();
    player?.dispose();
  }
}
