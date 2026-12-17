import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/city.dart';
import '../models/prayer.dart';

class NextPrayer {
  const NextPrayer(this.prayer, this.at, this.previousAt);

  final Prayer prayer;
  final DateTime at;

  /// The prayer before it, used to show how much of the wait has passed.
  final DateTime previousAt;
}

/// Reads the fixed timetable of the chosen city. Times repeat every year, so
/// they are looked up by month and day only.
class PrayerTimesService {
  PrayerTimesService(this.cities);

  final List<City> cities;
  late City city;
  late tz.Location location;
  Map<String, DayTimes> table = {};

  static Future<PrayerTimesService> load(String cityId) async {
    final list = jsonDecode(await rootBundle.loadString('assets/data/cities.json')) as List;
    final service = PrayerTimesService([for (final item in list) City.fromJson(item as Map<String, dynamic>)]);
    await service.selectCity(cityId);
    return service;
  }

  Future<void> selectCity(String id) async {
    city = cities.firstWhere((c) => c.id == id, orElse: () => cities.first);
    location = tz.getLocation(city.timezone);
    final json = jsonDecode(await rootBundle.loadString(city.timesAsset)) as Map<String, dynamic>;
    table = {
      for (final entry in (json['times'] as Map<String, dynamic>).entries)
        entry.key: DayTimes.fromJson(entry.value as Map<String, dynamic>),
    };
  }

  /// Now on the wall clock of the city, wherever the device is.
  tz.TZDateTime now() => tz.TZDateTime.now(location);

  DayTimes timesFor(DateTime day) {
    final month = '${day.month}'.padLeft(2, '0');
    final date = '${day.day}'.padLeft(2, '0');
    return table['$month-$date']!;
  }

  tz.TZDateTime timeOf(Prayer prayer, DateTime day) =>
      tz.TZDateTime(location, day.year, day.month, day.day, 0, timesFor(day)[prayer]);

  NextPrayer next([tz.TZDateTime? from]) {
    final start = from ?? now();
    final moments = [
      for (final offset in [-1, 0, 1])
        for (final prayer in Prayer.values)
          (prayer, timeOf(prayer, tz.TZDateTime(location, start.year, start.month, start.day + offset))),
    ];
    final index = moments.indexWhere((m) => m.$2.isAfter(start));
    return NextPrayer(moments[index].$1, moments[index].$2, moments[index - 1].$2);
  }
}
