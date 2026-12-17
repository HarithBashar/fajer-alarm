import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/dhikr.dart';
import 'json_store.dart';
import 'prayer_log_service.dart';

/// The adhkar texts and how often each one was read today.
class AdhkarService extends ChangeNotifier {
  AdhkarService(this.store);

  final JsonStore store;
  Map<DhikrCategory, List<Dhikr>> lists = {};
  Map<String, int> counts = {};
  String countsDay = '';

  Future<void> load() async {
    final json = jsonDecode(await rootBundle.loadString('assets/data/adhkar.json')) as Map<String, dynamic>;
    lists = {
      for (final category in json['categories'] as List)
        DhikrCategory.values.byName((category as Map)['id'] as String): [
          for (final item in category['items'] as List) Dhikr.fromJson(item as Map<String, dynamic>),
        ],
    };
    final saved = await store.read('adhkar') as Map<String, dynamic>?;
    countsDay = saved?['day'] as String? ?? '';
    counts = Map<String, int>.from(saved?['counts'] as Map? ?? {});
    startDay();
  }

  /// Counters start again every day.
  void startDay() {
    final today = PrayerLogService.keyOf(DateTime.now());
    if (countsDay == today) return;
    countsDay = today;
    counts = {};
  }

  int readCount(DhikrCategory category, Dhikr dhikr) => counts['${category.name}_${dhikr.id}'] ?? 0;

  bool isDone(DhikrCategory category, Dhikr dhikr) => readCount(category, dhikr) >= dhikr.count;

  double progress(DhikrCategory category) {
    final list = lists[category]!;
    return list.where((d) => isDone(category, d)).length / list.length;
  }

  Future<void> tap(DhikrCategory category, Dhikr dhikr) async {
    startDay();
    if (isDone(category, dhikr)) return;
    counts['${category.name}_${dhikr.id}'] = readCount(category, dhikr) + 1;
    await save();
  }

  Future<void> reset(DhikrCategory category) async {
    counts.removeWhere((key, _) => key.startsWith('${category.name}_'));
    await save();
  }

  Future<void> save() {
    notifyListeners();
    return store.write('adhkar', {'day': countsDay, 'counts': counts});
  }
}
