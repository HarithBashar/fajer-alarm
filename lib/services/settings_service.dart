import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:launch_at_startup/launch_at_startup.dart';

import '../models/dhikr.dart';
import 'json_store.dart';

class Reminder {
  const Reminder({required this.enabled, required this.hour, required this.minute});

  final bool enabled;
  final int hour;
  final int minute;

  Reminder copyWith({bool? enabled, int? hour, int? minute}) =>
      Reminder(enabled: enabled ?? this.enabled, hour: hour ?? this.hour, minute: minute ?? this.minute);
}

class SettingsService extends ChangeNotifier {
  SettingsService(this.store);

  final JsonStore store;

  /// Null follows the system.
  String? language;

  /// `system`, `light` or `dark`.
  String theme = 'system';
  String cityId = 'mosul';

  /// False until the language was chosen on the welcome page.
  bool onboarded = false;
  Map<DhikrCategory, Reminder> reminders = {
    DhikrCategory.waking: const Reminder(enabled: false, hour: 5, minute: 30),
    DhikrCategory.morning: const Reminder(enabled: false, hour: 6, minute: 30),
    DhikrCategory.evening: const Reminder(enabled: false, hour: 17, minute: 0),
  };

  String get effectiveLanguage {
    final wanted = language ?? PlatformDispatcher.instance.locale.languageCode;
    return wanted == 'ar' ? 'ar' : 'en';
  }

  Future<void> load() async {
    final json = await store.read('settings') as Map<String, dynamic>?;
    if (json == null) return;
    language = json['language'] as String?;
    onboarded = json['onboarded'] as bool? ?? false;
    theme = json['theme'] as String? ?? theme;
    cityId = json['cityId'] as String? ?? cityId;
    final saved = json['reminders'] as Map<String, dynamic>? ?? {};
    for (final category in DhikrCategory.values) {
      final item = saved[category.name] as Map<String, dynamic>?;
      if (item == null) continue;
      reminders[category] = Reminder(
        enabled: item['enabled'] as bool,
        hour: item['hour'] as int,
        minute: item['minute'] as int,
      );
    }
  }

  void setLanguage(String? value) {
    language = value;
    save();
  }

  void finishWelcome(String chosenLanguage) {
    language = chosenLanguage;
    onboarded = true;
    save();
  }

  void setCity(String id) {
    cityId = id;
    save();
  }

  void setTheme(String value) {
    theme = value;
    save();
  }

  void setReminder(DhikrCategory category, Reminder value) {
    reminders = {...reminders, category: value};
    save();
  }

  Future<void> save() {
    notifyListeners();
    return store.write('settings', {
      'language': language,
      'theme': theme,
      'cityId': cityId,
      'onboarded': onboarded,
      'reminders': {
        for (final entry in reminders.entries)
          entry.key.name: {'enabled': entry.value.enabled, 'hour': entry.value.hour, 'minute': entry.value.minute},
      },
    });
  }

  // launch at login (desktop only)

  LaunchAtLogin? loginItem;

  bool get opensAtLogin => (loginItem ??= createLoginItem())?.isEnabled ?? false;

  void setOpensAtLogin(bool value) {
    final item = loginItem ??= createLoginItem();
    value ? item?.enable() : item?.disable();
    notifyListeners();
  }

  LaunchAtLogin? createLoginItem() {
    final item = LaunchAtLogin.createWithIdAndDisplayName('fajer_alarm', 'Fajer Alarm');
    item?.setProgram(Platform.resolvedExecutable, const ['--hidden']);
    return item;
  }
}
