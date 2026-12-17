import 'package:timezone/timezone.dart' as tz;

import '../models/alarm.dart';
import 'prayer_times_service.dart';

/// Works out when alarms ring. Pure date logic, with no platform code.
class AlarmPlanner {
  const AlarmPlanner(this.times);

  final PrayerTimesService times;

  /// The moment [alarm] would ring on [day], ignoring its repeat days.
  DateTime timeOnDay(Alarm alarm, DateTime day) {
    final prayer = alarm.prayer;
    if (prayer != null) {
      return times.timeOf(prayer, day).subtract(Duration(minutes: alarm.minutesBefore));
    }
    // A custom alarm follows the clock of the device, like any other alarm.
    return DateTime(day.year, day.month, day.day, alarm.hour, alarm.minute);
  }

  /// The next time [alarm] rings after [from], or null when it is finished.
  DateTime? next(Alarm alarm, {DateTime? from}) {
    final start = from ?? DateTime.now();
    if (alarm.isOnce) {
      final at = alarm.onceAt;
      if (at != null) {
        final moment = DateTime.fromMillisecondsSinceEpoch(at);
        return moment.isAfter(start) ? moment : null;
      }
    }
    return upcoming(alarm, start, 9).firstOrNull;
  }

  Iterable<DateTime> upcoming(Alarm alarm, DateTime from, int days) sync* {
    final first = alarm.prayer == null ? from.toLocal() : tz.TZDateTime.from(from, times.location);
    for (var i = 0; i < days; i++) {
      final day = DateTime(first.year, first.month, first.day + i);
      if (!alarm.isOnce && !alarm.days.contains(day.weekday)) continue;
      final at = timeOnDay(alarm, day);
      if (at.isAfter(from)) yield at;
    }
  }

  /// Every ring of every enabled alarm in the coming [days], soonest first.
  List<Occurrence> plan(List<Alarm> alarms, {DateTime? from, int days = 60}) {
    final start = from ?? DateTime.now();
    final result = <Occurrence>[];
    for (final alarm in alarms.where((a) => a.enabled)) {
      if (alarm.isOnce) {
        final at = next(alarm, from: start);
        if (at != null) result.add(Occurrence(alarm: alarm, at: at));
      } else {
        result.addAll(upcoming(alarm, start, days).map((at) => Occurrence(alarm: alarm, at: at)));
      }
    }
    return result..sort((a, b) => a.at.compareTo(b.at));
  }
}
