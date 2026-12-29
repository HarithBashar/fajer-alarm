import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/alarm.dart';
import '../models/prayer.dart';
import '../services/app_services.dart';
import '../services/hijri.dart';
import '../services/nearest_city_service.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/ui_style.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page_frame.dart';
import 'about_screen.dart';
import 'sounds_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  Map<String, bool> permissions = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadPermissions();
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final settings = app.settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => PageFrame(
        title: strings.settings,
        children: [
          // language and appearance
          Reveal(
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final (i, (title, value, options, onChanged)) in [
                    (
                      strings.languageText,
                      settings.language ?? 'system',
                      {'system': strings.systemDefault, 'ar': 'عربي', 'en': 'English'},
                      (String value) {
                        settings.setLanguage(value == 'system' ? null : value);
                        app.alarms.reschedule();
                        app.alerts.sync();
                      },
                    ),
                    (
                      strings.appearance,
                      settings.theme,
                      {'system': strings.systemDefault, 'light': strings.light, 'dark': strings.dark},
                      settings.setTheme,
                    ),
                  ].indexed) ...[
                    if (i > 0) const RowDivider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(title, style: TextStyle(color: colors.text, fontSize: 16)),
                          const SizedBox(height: 10),
                          AppSegments<String>(value: value, options: options, onChanged: onChanged),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // city and sounds
          Reveal(
            index: 1,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  AppRow(
                    title: strings.city,
                    subtitle: strings.cityHint,
                    onTap: chooseCity,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(app.times.city.name[strings.language]!, style: TextStyle(color: colors.dim)),
                        const SizedBox(width: 6),
                        const ForwardArrow(),
                      ],
                    ),
                  ),
                  const RowDivider(),
                  AppRow(
                    title: strings.sounds,
                    leading: Icon(AppIcons.sound, color: colors.gold, size: 20),
                    trailing: ForwardArrow(size: 16),
                    onTap: () async {
                      await openPanel<void>(context, builder: (context) => const SoundsScreen());
                      await app.sounds.stopPreview();
                    },
                  ),
                ],
              ),
            ),
          ),

          // adhan takbir
          SectionTitle(strings.adhanTitle),
          Reveal(
            index: 2,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  AppRow(
                    leading: Icon(AppIcons.bell, color: colors.gold, size: 20),
                    title: strings.adhanTitle,
                    subtitle: strings.adhanHint,
                    trailing: AppSwitch(value: settings.adhan, label: strings.adhanTitle, onChanged: setAdhan),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 320),
                    curve: settle,
                    child: !settings.adhan
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // which recording
                                Text(strings.adhanVoice, style: TextStyle(color: colors.dim, fontSize: 13)),
                                const SizedBox(height: 8),
                                AppSegments<String>(
                                  value: settings.adhanVoice,
                                  options: {
                                    for (final v in const ['1', '2']) v: strings.adhanVoiceName(v),
                                  },
                                  onChanged: setAdhanVoice,
                                ),
                                const SizedBox(height: 14),

                                // which prayers
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final prayer in Prayer.values)
                                      PrayerChip(
                                        label: strings.prayer(prayer),
                                        selected: settings.adhanPrayers.contains(prayer),
                                        onTap: () {
                                          settings.toggleAdhanPrayer(prayer);
                                          app.alerts.sync();
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: QuietButton(label: strings.listen, onPressed: app.alerts.playTakbir),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),

          // sunnah reminders
          SectionTitle(strings.sunnahTitle),
          Reveal(
            index: 2,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final (i, name) in const ['duha', 'qiyam', 'mondayThursday', 'whiteDays'].indexed) ...[
                    if (i > 0) const RowDivider(),
                    AppRow(
                      title: strings.sunnahName(name),
                      subtitle: strings.sunnahHint(name),
                      trailing: AppSwitch(
                        value: settings.sunnah.contains(name),
                        label: strings.sunnahName(name),
                        onChanged: (value) => setSunnah(name, value),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // hijri date
          SectionTitle(strings.hijriAdjust),
          Reveal(
            index: 2,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.hijriDate(Hijri(settings.hijriOffset).of(app.times.now())),
                    style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppSegments<int>(
                      value: settings.hijriOffset,
                      options: {for (var d = -2; d <= 2; d++) d: strings.dayShift(d)},
                      onChanged: setHijriOffset,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(strings.hijriAdjustHint, style: TextStyle(color: colors.dim, fontSize: 13, height: 1.5)),
                ],
              ),
            ),
          ),

          // permissions on phones
          if (permissions.isNotEmpty) ...[
            SectionTitle(strings.permissions),
            Reveal(
              index: 2,
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final (i, entry) in permissions.entries.indexed) ...[
                      if (i > 0) const RowDivider(),
                      AppRow(
                        title: strings.permission(entry.key),
                        trailing: entry.value
                            ? Icon(AppIcons.check, color: colors.green)
                            : QuietButton(label: strings.allow, onPressed: () => request(entry.key)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          // computers
          if (isDesktopUi || Platform.isMacOS || Platform.isWindows) ...[
            const SizedBox(height: 14),
            Reveal(
              index: 2,
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: AppRow(
                  title: strings.openAtLogin,
                  subtitle: strings.desktopNote,
                  trailing: AppSwitch(
                    value: settings.opensAtLogin,
                    label: strings.openAtLogin,
                    onChanged: settings.setOpensAtLogin,
                  ),
                ),
              ),
            ),
          ],

          // developer check of the whole ringing path, debug builds only
          if (kDebugMode) ...[
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: AppRow(title: 'Debug: ring in 1 minute', onTap: testRing),
            ),
          ],

          // about and developer
          const SizedBox(height: 14),
          Reveal(
            index: 3,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: AppRow(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset('assets/icon/app_icon_rounded.png', width: 30, height: 30),
                ),
                title: strings.aboutDeveloper,
                trailing: const ForwardArrow(),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen())),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> chooseCity() async {
    final id = await openPanel<String>(context, height: 520, builder: (context) => const CityPicker());
    if (id == null || id == app.times.city.id) return;
    await app.times.selectCity(id);
    app.settings.setCity(id);
    // Alarms follow the new times, and the widgets are sent them again.
    await app.alarms.reschedule();
    await app.alerts.sync();
  }

  Future<void> setAdhan(bool value) async {
    if (value) await app.reminders.requestPermission();
    app.settings.setAdhan(value);
    await app.alerts.sync();
  }

  Future<void> setAdhanVoice(String value) async {
    app.settings.setAdhanVoice(value);
    await app.alerts.playTakbir(value);
    await app.alerts.sync();
  }

  Future<void> setSunnah(String name, bool value) async {
    if (value) await app.reminders.requestPermission();
    app.settings.setSunnah(name, value);
    await app.alerts.sync();
  }

  Future<void> setHijriOffset(int value) async {
    app.settings.setHijriOffset(value);
    await app.alarms.reschedule();
    await app.alerts.sync();
  }

  Future<void> testRing() async {
    final at = DateTime.now().add(const Duration(minutes: 1));
    final alarm = Alarm(id: app.alarms.newId, hour: at.hour, minute: at.minute, days: const {}, label: 'Test');
    await app.alarms.save(alarm);
    if (mounted) showMessage(context, 'Rings at ${at.hour}:${'${at.minute}'.padLeft(2, '0')}');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) loadPermissions();
  }

  Future<void> loadPermissions() async {
    final result = await app.native.permissions();
    if (mounted) setState(() => permissions = result);
  }

  Future<void> request(String name) async {
    await app.native.requestPermission(name);
    await loadPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// The cities the app has timetables for, and a button that suggests the
/// nearest one from a single approximate location read.
class CityPicker extends StatefulWidget {
  const CityPicker({super.key});

  @override
  State<CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<CityPicker> {
  bool isLocating = false;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    return PanelPage(
      title: strings.chooseCity,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // nearest city
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AppRow(
              leading: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: isLocating
                    ? SizedBox(
                        key: const ValueKey('busy'),
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: colors.gold),
                      )
                    : Icon(AppIcons.qibla, key: const ValueKey('idle'), color: colors.gold, size: 22),
              ),
              title: isLocating ? strings.locating : strings.suggestNearest,
              subtitle: strings.suggestHint,
              onTap: isLocating ? null : suggestNearest,
            ),
          ),
          const SizedBox(height: 14),

          // cities
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, city) in app.times.cities.indexed) ...[
                  if (i > 0) const RowDivider(),
                  AppRow(
                    leading: Icon(AppIcons.prayer(.fajr), color: colors.gold, size: 20),
                    title: city.name[strings.language]!,
                    subtitle: city.country[strings.language],
                    trailing: AnimatedScale(
                      scale: city.id == app.times.city.id ? 1 : 0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      child: Icon(AppIcons.check, color: colors.gold),
                    ),
                    onTap: () => Navigator.pop(context, city.id),
                  ),
                ],
              ],
            ),
          ),

          // note
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
            child: Text(strings.cityNote, style: TextStyle(color: colors.dim, fontSize: 13, height: 1.6)),
          ),
        ],
      ),
    );
  }

  Future<void> suggestNearest() async {
    final strings = Strings.of(context);
    setState(() => isLocating = true);
    final result = await const NearestCityService().find(app.times.cities);
    if (!mounted) return;
    setState(() => isLocating = false);
    final city = result.city;
    final name = city?.name[strings.language] ?? '';
    switch (result.status) {
      case NearestStatus.found:
        if (city!.id == app.times.city.id) {
          showMessage(context, strings.nearestAlready(name));
        } else {
          showMessage(context, strings.nearestChosen(name));
          Navigator.pop(context, city.id);
        }
      case NearestStatus.tooFar:
        showMessage(context, strings.nearestTooFar(name, result.kilometres));
      case NearestStatus.denied:
        showMessage(context, strings.locationDenied);
      case NearestStatus.deniedForever:
        showMessage(context, strings.locationDeniedForever);
      case NearestStatus.serviceOff:
        showMessage(context, strings.locationOff);
      case NearestStatus.failed:
        showMessage(context, strings.locationFailed);
    }
  }
}

/// A prayer that can be switched on or off with one tap.
class PrayerChip extends StatelessWidget {
  const PrayerChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Pressable(
      onTap: onTap,
      scale: .92,
      selected: selected,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: settle,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? colors.gold : colors.text.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? colors.onGold : colors.dim,
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
