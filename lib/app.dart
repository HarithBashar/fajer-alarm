import 'dart:ui';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import 'l10n/strings.dart';
import 'models/dhikr.dart';
import 'screens/adhkar_screen.dart';
import 'screens/alarms_screen.dart';
import 'screens/prayers_screen.dart';
import 'screens/qibla_screen.dart';
import 'screens/ringing_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/app_services.dart';
import 'services/native_bridge.dart';
import 'theme/app_icons.dart';
import 'theme/app_theme.dart';
import 'theme/ui_style.dart';
import 'widgets/controls.dart';
import 'widgets/motion.dart';
import 'widgets/sky.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey();

class FajerApp extends StatelessWidget {
  const FajerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.settings,
      builder: (context, _) => MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => Strings.of(context).appName,
        locale: Locale(app.settings.effectiveLanguage),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [...GlobalMaterialLocalizations.delegates, fluent.FluentLocalizations.delegate],
        themeMode: switch (app.settings.theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        theme: materialTheme(AppColors.morning, app.settings.effectiveLanguage),
        darkTheme: materialTheme(AppColors.night, app.settings.effectiveLanguage),
        themeAnimationDuration: const Duration(milliseconds: 500),
        builder: (context, child) {
          final colors = AppColors.of(context);
          final content = SkyBackground(
            child: Stack(
              children: [
                child!,

                // the ringing screen covers everything
                ListenableBuilder(
                  listenable: app.ringing,
                  builder: (context, _) {
                    final ringing = app.ringing.current;
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 600),
                      switchInCurve: settle,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(scale: Tween(begin: 1.06, end: 1.0).animate(animation), child: child),
                      ),
                      child: ringing == null
                          ? const SizedBox.shrink()
                          : RingingScreen(
                              key: ValueKey(ringing.alarmId),
                              title: ringing.title,
                              body: ringing.body,
                              challenge: ringing.challenge,
                              onStop: app.ringing.stop,
                            ),
                    );
                  },
                ),
              ],
            ),
          );
          // The bundled Arabic face in Arabic, the system's own in English.
          final themed = DefaultTextStyle.merge(
            style: TextStyle(color: colors.text, fontFamily: fontFor(app.settings.effectiveLanguage)),
            child: content,
          );
          if (uiStyle != UiStyle.windows) return themed;
          return fluent.FluentTheme(data: fluentTheme(colors, app.settings.effectiveLanguage), child: themed);
        },
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 700),
          switchInCurve: settle,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: Tween(begin: .97, end: 1.0).animate(animation), child: child),
          ),
          child: app.settings.onboarded ? const AppShell() : const WelcomeScreen(),
        ),
      ),
    );
  }
}

/// The main navigation, drawn the way each system draws it.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.reminders.onOpen = openAdhkar;
    app.native.onShared = importShared;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      app.reminders.start().then((_) => app.alerts.sync());
      app.alerts.start();
      importShared();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final tabs = [
      (strings.alarms, AppIcons.alarms),
      (strings.prayers, AppIcons.prayers),
      (strings.adhkar, AppIcons.adhkar),
      (strings.qibla, AppIcons.qibla),
      (strings.settings, AppIcons.settings),
    ];
    final pages = const [AlarmsScreen(), PrayersScreen(), AdhkarScreen(), QiblaScreen(), SettingsScreen()];

    // the current page, cross-fading and rising slightly on change
    final body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: settle,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, .015), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(index), child: pages[index]),
    );

    // windows
    if (uiStyle == UiStyle.windows) {
      return fluent.NavigationView(
        titleBar: fluent.TitleBar(title: Text(strings.appName)),
        pane: fluent.NavigationPane(
          selected: index,
          onChanged: select,
          displayMode: fluent.PaneDisplayMode.auto,
          items: [
            for (final (i, tab) in tabs.indexed.take(4))
              fluent.PaneItem(icon: Icon(tab.$2), title: Text(tab.$1), body: i == index ? body : const SizedBox()),
          ],
          footerItems: [
            fluent.PaneItem(
              icon: Icon(tabs[4].$2),
              title: Text(tabs[4].$1),
              body: index == 4 ? body : const SizedBox(),
            ),
          ],
        ),
      );
    }

    // macos
    if (uiStyle == UiStyle.macos) {
      // Material above the whole row: texts outside one get Flutter's yellow underline.
      return Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  width: 220,
                  color: colors.isDark ? const Color(0x33000000) : const Color(0x66FFFFFF),
                  padding: const EdgeInsets.fromLTRB(10, 52, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 10, bottom: 10),
                        child: Text(
                          strings.appName,
                          style: TextStyle(color: colors.dim, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      for (final (i, tab) in tabs.indexed)
                        SidebarItem(label: tab.$1, icon: tab.$2, selected: i == index, onTap: () => select(i)),
                    ],
                  ),
                ),
              ),
            ),
            Container(width: .7, color: colors.cardLine),
            Expanded(child: body),
          ],
        ),
      );
    }

    // android
    if (uiStyle == UiStyle.android) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: select,
          backgroundColor: colors.sheet.withValues(alpha: .92),
          animationDuration: const Duration(milliseconds: 500),
          destinations: [for (final tab in tabs) NavigationDestination(icon: Icon(tab.$2), label: tab.$1)],
        ),
      );
    }

    // ios: a floating glass bar with a sliding highlight
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: body,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 8),
        child: Center(
          heightFactor: 1,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 18),
            constraints: const BoxConstraints(maxWidth: 520),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 30, offset: const Offset(0, 10)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  height: 66,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: colors.isDark ? const Color(0x661A2547) : const Color(0x99FFFFFF),
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(color: Colors.white.withValues(alpha: colors.isDark ? .12 : .6), width: .8),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth / tabs.length;
                      return Stack(
                        children: [
                          AnimatedPositionedDirectional(
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutBack,
                            start: width * index,
                            top: 0,
                            bottom: 0,
                            width: width,
                            child: Container(
                              decoration: BoxDecoration(
                                color: colors.gold.withValues(alpha: .2),
                                borderRadius: BorderRadius.circular(31),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (final (i, tab) in tabs.indexed)
                                Expanded(
                                  child: Pressable(
                                    onTap: () => select(i),
                                    scale: .9,
                                    selected: i == index,
                                    semanticLabel: tab.$1,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        AnimatedScale(
                                          scale: i == index ? 1.12 : 1,
                                          duration: const Duration(milliseconds: 400),
                                          curve: Curves.easeOutBack,
                                          child: Icon(tab.$2, size: 23, color: i == index ? colors.gold : colors.dim),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          tab.$1,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: i == index ? colors.gold : colors.dim,
                                            fontWeight: i == index ? FontWeight.w600 : FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    app.ringing.refresh();
    app.adhkar.startDay();
    app.alarms.reschedule();
    app.alerts.sync();
    importShared();
  }

  void select(int next) {
    if (next == index) return;
    setState(() => index = next);
  }

  void openAdhkar(DhikrCategory category) {
    setState(() => index = 2);
    final context = navigatorKey.currentContext;
    if (context != null) AdhkarScreen.openCategory(context, category);
  }

  /// Saves clips that were shared to the app from other apps.
  Future<void> importShared() async {
    final files = await app.native.takeShared();
    for (final file in files) {
      try {
        await app.sounds.import(file);
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) showMessage(context, Strings.of(context).imported);
      } on Exception catch (error) {
        final context = navigatorKey.currentContext;
        if (context == null || !context.mounted) continue;
        final strings = Strings.of(context);
        showMessage(
          context,
          error is ImportException ? strings.importError(error.code) : strings.importError('failed'),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class SidebarItem extends StatelessWidget {
  const SidebarItem({super.key, required this.label, required this.icon, required this.selected, required this.onTap});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Pressable(
      onTap: onTap,
      scale: .98,
      selected: selected,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? colors.gold.withValues(alpha: .22) : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: selected ? colors.gold : colors.dim),
            const SizedBox(width: 9),
            Text(label, style: TextStyle(color: colors.text, fontSize: 13.5)),
          ],
        ),
      ),
    );
  }
}
