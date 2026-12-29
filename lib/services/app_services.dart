import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'adhkar_service.dart';
import 'alarm_planner.dart';
import 'alarm_service.dart';
import 'json_store.dart';
import 'native_bridge.dart';
import 'prayer_alerts.dart';
import 'prayer_log_service.dart';
import 'prayer_times_service.dart';
import 'reminder_service.dart';
import 'ringing_service.dart';
import 'settings_service.dart';
import 'sound_library.dart';
import 'tasbih_service.dart';

/// Every service of the app, created once in main().
late final AppServices app;

class AppServices {
  AppServices({
    required this.settings,
    required this.native,
    required this.times,
    required this.sounds,
    required this.alarms,
    required this.ringing,
    required this.prayerLog,
    required this.adhkar,
    required this.reminders,
    required this.alerts,
    required this.tasbih,
  });

  final SettingsService settings;
  final NativeBridge native;
  final PrayerTimesService times;
  final SoundLibrary sounds;
  final AlarmService alarms;
  final RingingService ringing;
  final PrayerLogService prayerLog;
  final AdhkarService adhkar;
  final ReminderService reminders;
  final PrayerAlerts alerts;
  final TasbihService tasbih;

  static Future<AppServices> load() async {
    tz_data.initializeTimeZones();
    final store = await JsonStore.open();
    final native = NativeBridge();
    final settings = SettingsService(store);
    await settings.load();
    final times = await PrayerTimesService.load(settings.cityId);
    // The device's own zone name is not needed: the only use of tz.local is the
    // adhkar reminders, and a fixed-offset match of the device clock is enough.
    tz.setLocalLocation(deviceLocation(times.location));
    final sounds = SoundLibrary(store, native);
    await sounds.load();
    final alarms = AlarmService(
      store: store,
      planner: AlarmPlanner(times),
      native: native,
      sounds: sounds,
      settings: settings,
    );
    await alarms.load();
    final prayerLog = PrayerLogService(store);
    await prayerLog.load();
    final adhkar = AdhkarService(store);
    await adhkar.load();
    final tasbih = TasbihService(store);
    await tasbih.load();
    return AppServices(
      settings: settings,
      native: native,
      times: times,
      sounds: sounds,
      alarms: alarms,
      ringing: RingingService(alarms),
      prayerLog: prayerLog,
      adhkar: adhkar,
      reminders: ReminderService(settings),
      alerts: PrayerAlerts(settings: settings, times: times),
      tasbih: tasbih,
    );
  }

  static tz.Location deviceLocation(tz.Location preferred) {
    final now = DateTime.now();
    final summer = DateTime(now.year, 7);
    final winter = DateTime(now.year);
    bool matches(tz.Location place) =>
        tz.TZDateTime.from(summer, place).timeZoneOffset == summer.timeZoneOffset &&
        tz.TZDateTime.from(winter, place).timeZoneOffset == winter.timeZoneOffset;
    if (matches(preferred)) return preferred;
    return tz.timeZoneDatabase.locations.values.firstWhere(matches, orElse: () => preferred);
  }
}
