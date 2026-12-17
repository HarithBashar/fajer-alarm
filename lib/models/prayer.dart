/// The five daily prayers. Sunrise is not a prayer, so it is kept separately
/// in [DayTimes].
enum Prayer { fajr, dhuhr, asr, maghrib, isha }

/// Minutes after midnight for every time of one day.
class DayTimes {
  const DayTimes({required this.sunrise, required this.prayers});

  final int sunrise;
  final Map<Prayer, int> prayers;

  int operator [](Prayer prayer) => prayers[prayer]!;

  factory DayTimes.fromJson(Map<String, dynamic> json) => DayTimes(
    sunrise: parseMinutes(json['sunrise'] as String),
    prayers: {for (final p in Prayer.values) p: parseMinutes(json[p.name] as String)},
  );

  static int parseMinutes(String text) {
    final parts = text.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}
