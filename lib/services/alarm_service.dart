import 'package:flutter/foundation.dart';

import '../l10n/strings.dart';
import '../models/alarm.dart';
import '../models/prayer.dart';
import 'alarm_planner.dart';
import 'hijri.dart';
import 'json_store.dart';
import 'native_bridge.dart';
import 'settings_service.dart';
import 'sound_library.dart';

/// Keeps the list of alarms and hands their coming rings to the system.
class AlarmService extends ChangeNotifier {
  AlarmService({
    required this.store,
    required this.planner,
    required this.native,
    required this.sounds,
    required this.settings,
  });

  final JsonStore store;
  final AlarmPlanner planner;
  final NativeBridge native;
  final SoundLibrary sounds;
  final SettingsService settings;
  List<Alarm> alarms = [];

  /// Coming rings, soonest first.
  List<Occurrence> planned = [];

  Occurrence? get nextRing {
    final now = DateTime.now();
    return planned.where((o) => o.at.isAfter(now)).firstOrNull;
  }

  Future<void> load() async {
    final json = await store.read('alarms') as List<dynamic>?;
    alarms = json == null
        ? [const Alarm(id: 1, prayer: Prayer.fajr, enabled: false)]
        : [for (final item in json) Alarm.fromJson(item as Map<String, dynamic>)];
    await reschedule();
  }

  int get newId => alarms.fold(0, (highest, a) => a.id > highest ? a.id : highest) + 1;

  Future<void> save(Alarm alarm) async {
    final ready = prepareOnce(alarm);
    final exists = alarms.any((a) => a.id == alarm.id);
    alarms = exists ? [for (final a in alarms) a.id == alarm.id ? ready : a] : [...alarms, ready];
    await persist();
  }

  Future<void> setEnabled(Alarm alarm, bool enabled) => save(alarm.copyWith(enabled: enabled));

  Future<void> remove(Alarm alarm) async {
    alarms = alarms.where((a) => a.id != alarm.id).toList();
    await persist();
  }

  /// Fixes the moment of a one-time alarm when it is switched on.
  Alarm prepareOnce(Alarm alarm) {
    final open = alarm.copyWith(clearOnceAt: true);
    if (!alarm.isOnce || !alarm.enabled) return open;
    return open.copyWith(onceAt: planner.next(open)?.millisecondsSinceEpoch);
  }

  /// Switches off one-time alarms that already rang, then schedules the rest.
  Future<void> reschedule() async {
    alarms = [
      for (final a in alarms)
        a.enabled && a.isOnce && planner.next(a) == null ? a.copyWith(enabled: false, clearOnceAt: true) : a,
    ];
    await persist();
  }

  Future<void> persist() async {
    planned = planner.plan(alarms);
    notifyListeners();
    await store.write('alarms', [for (final a in alarms) a.toJson()]);
    final strings = Strings(settings.effectiveLanguage);
    await native.setAlarms([
      for (final ring in planned.take(400))
        {
          ...payload(ring.alarm, strings),
          'at': ring.at.millisecondsSinceEpoch,
          'stopLabel': strings.stop,
          'openLabel': strings.openChallenge,
        },
    ]);
    await native.updateWidgets(widgetData(strings));
  }

  /// What the home screen widgets show, in the user's language.
  Map<String, Object?> widgetData(Strings strings) {
    final times = planner.times;
    final now = times.now();
    // The next ring of each alarm, not the same alarm on following days.
    final seen = <int>{};
    final upcoming = [
      for (final ring in planned.where((o) => o.at.isAfter(DateTime.now()) && seen.add(o.alarm.id)).take(5))
        {
          'title': strings.alarmTitle(ring.alarm),
          'time': ClockText(ring.at.hour * 60 + ring.at.minute, strings).toString(),
          'days': strings.days(ring.alarm.days),
          'at': ring.at.millisecondsSinceEpoch,
        },
    ];
    final hijri = Hijri(settings.hijriOffset);
    return {
      'language': strings.language,
      // The Hijri date of each coming day, picked by the widget at midnight.
      'hijri': [
        for (var day = 0; day < 8; day++)
          () {
            final date = DateTime(now.year, now.month, now.day + day);
            final value = hijri.of(date);
            return {
              'date': '${date.year}-${'${date.month}'.padLeft(2, '0')}-${'${date.day}'.padLeft(2, '0')}',
              'text': strings.hijriDate(value),
              'short': strings.hijriShort(value),
            };
          }(),
      ],
      'city': times.city.name[strings.language],
      'nextPrayer': strings.nextPrayer,
      'noAlarms': strings.noAlarms,
      'alarmsTitle': strings.alarms,
      'prayers': [
        for (var day = 0; day < 7; day++)
          for (final prayer in Prayer.values)
            () {
              final at = times.timeOf(prayer, DateTime(now.year, now.month, now.day + day));
              return {
                'name': strings.prayer(prayer),
                'at': at.millisecondsSinceEpoch,
                'time': ClockText(at.hour * 60 + at.minute, strings).toString(),
              };
            }(),
      ],
      'alarms': upcoming,
    };
  }

  Map<String, Object?> payload(Alarm alarm, Strings strings) {
    final sound = sounds.byId(alarm.soundId);
    return {
      'alarmId': alarm.id,
      'title': strings.alarmTitle(alarm),
      'body': strings.alarmSubtitle(alarm),
      'challenge': alarm.challenge,
      'vibrate': alarm.vibrate,
      'soundId': sound.id,
      'asset': sound.asset,
      'file': sound.isUser ? sounds.pathOf(sound) : null,
      'clipStartMs': sound.clipStartMs,
      'durationMs': sound.durationMs,
    };
  }
}
