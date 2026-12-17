import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings.dart';
import '../models/dhikr.dart';
import 'settings_service.dart';

/// Daily adhkar reminders, made on the device without any server.
class ReminderService {
  ReminderService(this.settings);

  final SettingsService settings;
  final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();

  /// Called with the category of a tapped reminder.
  void Function(DhikrCategory)? onOpen;
  Timer? clock;
  String lastShown = '';

  static const int firstId = 9000;

  /// Windows cannot repeat a notification daily, so the app shows it on time.
  bool get showsInApp => Platform.isWindows || Platform.isLinux;

  Future<void> start() async {
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Open'),
        windows: WindowsInitializationSettings(
          appName: 'Fajer Alarm',
          appUserModelId: 'dev.harith.fajeralarm',
          guid: '7d0c3f5a-5c0b-4a53-9d0e-6c2f1b7a9e41',
        ),
      ),
      onDidReceiveNotificationResponse: (response) => open(response.payload),
    );
    final launch = showsInApp ? null : await plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) open(launch!.notificationResponse?.payload);
    if (showsInApp) clock = Timer.periodic(const Duration(seconds: 20), (_) => checkClock());
    await sync();
  }

  void open(String? payload) {
    for (final category in DhikrCategory.values) {
      if (category.name == payload) onOpen?.call(category);
    }
  }

  /// Returns whether notifications may be shown.
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) {
      final ios = plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    }
    if (Platform.isMacOS) {
      final mac = plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>();
      return await mac?.requestPermissions(alert: true, sound: true) ?? false;
    }
    return true;
  }

  Future<void> sync() async {
    if (showsInApp) return;
    final strings = Strings(settings.effectiveLanguage);
    for (final category in DhikrCategory.values) {
      final id = firstId + category.index;
      await plugin.cancel(id: id);
      final reminder = settings.reminders[category]!;
      if (!reminder.enabled) continue;
      await plugin.zonedSchedule(
        id: id,
        title: strings.dhikrCategory(category),
        body: strings.reminderBody,
        payload: category.name,
        scheduledDate: nextTime(reminder),
        notificationDetails: details(strings),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  tz.TZDateTime nextTime(Reminder reminder) {
    final now = tz.TZDateTime.now(tz.local);
    final today = tz.TZDateTime(tz.local, now.year, now.month, now.day, reminder.hour, reminder.minute);
    return today.isAfter(now) ? today : today.add(const Duration(days: 1));
  }

  NotificationDetails details(Strings strings) => NotificationDetails(
    android: AndroidNotificationDetails('adhkar', strings.adhkar),
    iOS: const DarwinNotificationDetails(),
    macOS: const DarwinNotificationDetails(),
  );

  void checkClock() {
    final now = DateTime.now();
    for (final entry in settings.reminders.entries) {
      final reminder = entry.value;
      final stamp = '${entry.key.name}-${now.day}';
      if (!reminder.enabled || lastShown == stamp) continue;
      if (reminder.hour != now.hour || reminder.minute != now.minute) continue;
      lastShown = stamp;
      final strings = Strings(settings.effectiveLanguage);
      plugin.show(
        id: firstId + entry.key.index,
        title: strings.dhikrCategory(entry.key),
        body: strings.reminderBody,
        payload: entry.key.name,
        notificationDetails: details(strings),
      );
    }
  }
}
