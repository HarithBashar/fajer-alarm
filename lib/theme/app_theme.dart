import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import 'ui_style.dart';

/// The colours of the sky before dawn, and of the morning after it.
class AppColors {
  const AppColors({
    required this.isDark,
    required this.sky,
    required this.card,
    required this.cardLine,
    required this.text,
    required this.dim,
    required this.gold,
    required this.onGold,
    required this.green,
    required this.danger,
    required this.sheet,
  });

  final bool isDark;

  /// Page background, top to bottom.
  final List<Color> sky;
  final Color card;
  final Color cardLine;
  final Color text;
  final Color dim;
  final Color gold;
  final Color onGold;
  final Color green;
  final Color danger;

  /// Solid background of sheets and dialogs.
  final Color sheet;

  static const night = AppColors(
    isDark: true,
    sky: [Color(0xFF060B1F), Color(0xFF0D1838), Color(0xFF1B2A55)],
    card: Color(0x14FFFFFF),
    cardLine: Color(0x1FFFFFFF),
    text: Color(0xFFF6F2E8),
    dim: Color(0xFFA9B2CF),
    gold: Color(0xFFE8C274),
    onGold: Color(0xFF1C1503),
    green: Color(0xFF6CC9A1),
    danger: Color(0xFFFF7B72),
    sheet: Color(0xFF0F1935),
  );

  static const morning = AppColors(
    isDark: false,
    sky: [Color(0xFFD9E6F7), Color(0xFFEFF1F4), Color(0xFFFBF1E0)],
    card: Color(0xD9FFFFFF),
    cardLine: Color(0x14142140),
    text: Color(0xFF14213F),
    dim: Color(0xFF56617E),
    gold: Color(0xFF8F6410),
    onGold: Color(0xFFFFFFFF),
    green: Color(0xFF1C7A58),
    danger: Color(0xFFC0342B),
    sheet: Color(0xFFF7F5F0),
  );

  static AppColors of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? night : morning;
}

/// The app's Arabic face, bundled so it looks the same on every system. It
/// carries its own Latin letters and Western digits too.
const String arabicFont = 'IBMPlexSansArabic';

/// The font for [language]: the bundled Arabic face, or the system's own for
/// English (Segoe UI on Windows).
String? fontFor(String language) => language == 'ar' ? arabicFont : (uiStyle == UiStyle.windows ? 'Segoe UI' : null);

/// Text of the adhkar: a naskh face with room for the vowel marks. It names
/// the system naskh faces itself, so it does not take the app's sans face.
const TextStyle naskh = TextStyle(
  fontFamily: 'Geeza Pro',
  fontFamilyFallback: ['Noto Naskh Arabic', 'Sakkal Majalla', 'Traditional Arabic'],
  fontSize: 21,
  height: 2,
);

ThemeData materialTheme(AppColors colors, String language) {
  final font = fontFor(language);
  final brightness = colors.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFFD9A441), brightness: brightness).copyWith(
    primary: colors.gold,
    onPrimary: colors.onGold,
    surface: colors.sheet,
    onSurface: colors.text,
    onSurfaceVariant: colors.dim,
    secondaryContainer: colors.gold.withValues(alpha: .2),
    onSecondaryContainer: colors.text,
    error: colors.danger,
  );
  return ThemeData(
    colorScheme: scheme,
    brightness: brightness,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: colors.sheet,
    splashFactory: uiStyle == UiStyle.android ? null : NoSplash.splashFactory,
    platform: switch (uiStyle) {
      UiStyle.ios => TargetPlatform.iOS,
      UiStyle.macos => TargetPlatform.macOS,
      UiStyle.windows => TargetPlatform.windows,
      UiStyle.android => TargetPlatform.android,
    },
    fontFamily: font,
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      textTheme: cupertinoText(font),
      primaryColor: colors.gold,
      scaffoldBackgroundColor: Colors.transparent,
    ),
  );
}

/// Cupertino widgets keep their own text styles, so they are given the font too.
CupertinoTextThemeData? cupertinoText(String? font) {
  if (font == null) return null;
  const base = CupertinoTextThemeData();
  TextStyle withFont(TextStyle style) => style.copyWith(fontFamily: font);
  return base.copyWith(
    textStyle: withFont(base.textStyle),
    actionTextStyle: withFont(base.actionTextStyle),
    tabLabelTextStyle: withFont(base.tabLabelTextStyle),
    navTitleTextStyle: withFont(base.navTitleTextStyle),
    navLargeTitleTextStyle: withFont(base.navLargeTitleTextStyle),
    navActionTextStyle: withFont(base.navActionTextStyle),
    pickerTextStyle: withFont(base.pickerTextStyle),
    dateTimePickerTextStyle: withFont(base.dateTimePickerTextStyle),
  );
}

fluent.FluentThemeData fluentTheme(AppColors colors, String language) => fluent.FluentThemeData(
  brightness: colors.isDark ? Brightness.dark : Brightness.light,
  fontFamily: fontFor(language) ?? 'Segoe UI',
  scaffoldBackgroundColor: Colors.transparent,
  accentColor: fluent.AccentColor.swatch({
    'darkest': colors.gold,
    'darker': colors.gold,
    'dark': colors.gold,
    'normal': colors.gold,
    'light': colors.gold,
    'lighter': colors.gold,
    'lightest': colors.gold,
  }),
);
