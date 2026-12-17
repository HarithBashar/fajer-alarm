import 'package:flutter/foundation.dart';

import '../models/prayer.dart';
import 'json_store.dart';

/// Which prayers were marked as prayed on which day.
class PrayerLogService extends ChangeNotifier {
  PrayerLogService(this.store);

  final JsonStore store;
  Map<String, Set<Prayer>> log = {};

  static String keyOf(DateTime day) => '${day.year}-${'${day.month}'.padLeft(2, '0')}-${'${day.day}'.padLeft(2, '0')}';

  Future<void> load() async {
    final json = await store.read('prayers') as Map<String, dynamic>? ?? {};
    log = {
      for (final entry in json.entries)
        entry.key: {for (final name in entry.value as List) Prayer.values.byName(name as String)},
    };
  }

  Set<Prayer> on(DateTime day) => log[keyOf(day)] ?? const {};

  bool isFull(DateTime day) => on(day).length == Prayer.values.length;

  Future<void> toggle(DateTime day, Prayer prayer) {
    final done = {...on(day)};
    if (!done.remove(prayer)) done.add(prayer);
    log = {...log, keyOf(day): done};
    notifyListeners();
    return store.write('prayers', {
      for (final entry in log.entries)
        if (entry.value.isNotEmpty) entry.key: [for (final p in entry.value) p.name],
    });
  }

  /// Complete days in a row up to [today]. An unfinished today does not break
  /// the streak, because its prayers may still be ahead.
  int streak(DateTime today) {
    var day = DateTime(today.year, today.month, today.day);
    if (!isFull(day)) day = DateTime(day.year, day.month, day.day - 1);
    var count = 0;
    while (isFull(day)) {
      count++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return count;
  }

  int get bestStreak {
    var best = 0;
    for (final key in log.keys) {
      final day = DateTime.parse(key);
      if (!isFull(day) || isFull(DateTime(day.year, day.month, day.day - 1))) continue;
      var count = 0;
      while (isFull(DateTime(day.year, day.month, day.day + count))) {
        count++;
      }
      if (count > best) best = count;
    }
    return best;
  }

  /// Share of the last [days] on which [prayer] was prayed, from 0 to 1.
  /// Days before the first mark are not counted against the user.
  double rate(Prayer prayer, DateTime today, {int days = 30}) {
    final keys = log.entries.where((e) => e.value.isNotEmpty).map((e) => e.key).toList()..sort();
    if (keys.isEmpty) return 0;
    final end = DateTime.utc(today.year, today.month, today.day);
    final first = DateTime.parse('${keys.first}T00:00:00Z');
    final span = (end.difference(first).inDays + 1).clamp(1, days);
    var done = 0;
    for (var i = 0; i < span; i++) {
      if (on(DateTime(today.year, today.month, today.day - i)).contains(prayer)) done++;
    }
    return done / span;
  }
}
