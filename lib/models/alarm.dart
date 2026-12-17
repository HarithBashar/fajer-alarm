import 'prayer.dart';

const Set<int> everyDay = {1, 2, 3, 4, 5, 6, 7};

/// One alarm. With a [prayer] it follows that prayer's time and rings
/// [minutesBefore] it; without one it rings at [hour]:[minute].
class Alarm {
  const Alarm({
    required this.id,
    this.prayer,
    this.minutesBefore = 10,
    this.hour = 6,
    this.minute = 0,
    this.days = everyDay,
    this.label = '',
    this.soundId = 'fajr_ya_qawmana',
    this.challenge = true,
    this.vibrate = true,
    this.enabled = true,
    this.onceAt,
  });

  final int id;
  final Prayer? prayer;
  final int minutesBefore;
  final int hour;
  final int minute;

  /// [DateTime.weekday] values. Empty means the alarm rings once.
  final Set<int> days;
  final String label;
  final String soundId;

  /// Whether stopping needs the five squares.
  final bool challenge;
  final bool vibrate;
  final bool enabled;

  /// When a one-time alarm rings, in milliseconds since epoch.
  final int? onceAt;

  bool get isOnce => days.isEmpty;

  Alarm copyWith({
    Prayer? prayer,
    bool clearPrayer = false,
    int? minutesBefore,
    int? hour,
    int? minute,
    Set<int>? days,
    String? label,
    String? soundId,
    bool? challenge,
    bool? vibrate,
    bool? enabled,
    int? onceAt,
    bool clearOnceAt = false,
  }) => Alarm(
    id: id,
    prayer: clearPrayer ? null : prayer ?? this.prayer,
    minutesBefore: minutesBefore ?? this.minutesBefore,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    days: days ?? this.days,
    label: label ?? this.label,
    soundId: soundId ?? this.soundId,
    challenge: challenge ?? this.challenge,
    vibrate: vibrate ?? this.vibrate,
    enabled: enabled ?? this.enabled,
    onceAt: clearOnceAt ? null : onceAt ?? this.onceAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'prayer': prayer?.name,
    'minutesBefore': minutesBefore,
    'hour': hour,
    'minute': minute,
    'days': days.toList()..sort(),
    'label': label,
    'soundId': soundId,
    'challenge': challenge,
    'vibrate': vibrate,
    'enabled': enabled,
    'onceAt': onceAt,
  };

  factory Alarm.fromJson(Map<String, dynamic> json) => Alarm(
    id: json['id'] as int,
    prayer: json['prayer'] == null ? null : Prayer.values.byName(json['prayer'] as String),
    minutesBefore: json['minutesBefore'] as int,
    hour: json['hour'] as int,
    minute: json['minute'] as int,
    days: Set<int>.from(json['days'] as List),
    label: json['label'] as String,
    soundId: json['soundId'] as String,
    challenge: json['challenge'] as bool,
    vibrate: json['vibrate'] as bool,
    enabled: json['enabled'] as bool,
    onceAt: json['onceAt'] as int?,
  );
}

/// One moment at which an alarm rings.
class Occurrence {
  const Occurrence({required this.alarm, required this.at});

  final Alarm alarm;
  final DateTime at;
}
