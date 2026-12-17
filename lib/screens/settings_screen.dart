import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/alarm.dart';
import '../services/app_services.dart';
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
                    trailing: Text(
                      '${app.times.city.name[strings.language]}${strings.isArabic ? '، ' : ', '}${app.times.city.country[strings.language]}',
                      style: TextStyle(color: colors.dim),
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
