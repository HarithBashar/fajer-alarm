import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import '../models/prayer.dart';
import 'ui_style.dart';

/// The same meaning drawn with each system's own icon set.
class AppIcons {
  static IconData pick(IconData apple, IconData material, IconData windows) => switch (uiStyle) {
    UiStyle.ios || UiStyle.macos => apple,
    UiStyle.android => material,
    UiStyle.windows => windows,
  };

  static IconData get alarms => pick(CupertinoIcons.alarm_fill, Icons.alarm, fluent.FluentIcons.alarm_clock);
  static IconData get prayers => pick(CupertinoIcons.tree, Icons.park, fluent.FluentIcons.leave);
  static IconData get adhkar => pick(CupertinoIcons.book_fill, Icons.menu_book, fluent.FluentIcons.reading_mode);
  static IconData get qibla => pick(CupertinoIcons.compass_fill, Icons.explore, fluent.FluentIcons.compass_n_w);
  static IconData get settings => pick(CupertinoIcons.gear_solid, Icons.settings, fluent.FluentIcons.settings);
  static IconData get add => pick(CupertinoIcons.add, Icons.add, fluent.FluentIcons.add);
  static IconData get close => pick(CupertinoIcons.xmark, Icons.close, fluent.FluentIcons.chrome_close);
  static IconData get delete => pick(CupertinoIcons.delete, Icons.delete_outline, fluent.FluentIcons.delete);
  static IconData get play => pick(CupertinoIcons.play_fill, Icons.play_arrow, fluent.FluentIcons.play_solid);
  static IconData get stop => pick(CupertinoIcons.stop_fill, Icons.stop, fluent.FluentIcons.stop_solid);
  static IconData get check => pick(CupertinoIcons.check_mark, Icons.check, fluent.FluentIcons.check_mark);
  static IconData get sound => pick(CupertinoIcons.music_note_2, Icons.music_note, fluent.FluentIcons.music_note);
  static IconData get edit => pick(CupertinoIcons.pencil, Icons.edit_outlined, fluent.FluentIcons.edit);
  static IconData get warning =>
      pick(CupertinoIcons.exclamationmark_shield_fill, Icons.gpp_maybe, fluent.FluentIcons.shield_alert);
  static IconData get flame =>
      pick(CupertinoIcons.flame_fill, Icons.local_fire_department, fluent.FluentIcons.lightning_bolt);
  static IconData get star => pick(CupertinoIcons.star_fill, Icons.star, fluent.FluentIcons.favorite_star_fill);
  static IconData get bell => pick(CupertinoIcons.bell_fill, Icons.notifications, fluent.FluentIcons.ringer);
  static IconData get calendar => pick(CupertinoIcons.calendar, Icons.calendar_month, fluent.FluentIcons.calendar);
  static IconData get sunrise => pick(CupertinoIcons.sunrise, Icons.wb_sunny_outlined, fluent.FluentIcons.sunny);
  static IconData get tasbih =>
      pick(CupertinoIcons.circle_grid_hex_fill, Icons.blur_circular, fluent.FluentIcons.circle_ring);
  static IconData get moon => pick(CupertinoIcons.moon_fill, Icons.dark_mode, fluent.FluentIcons.clear_night);
  static IconData get restart => pick(CupertinoIcons.refresh, Icons.refresh, fluent.FluentIcons.refresh);

  // Chevrons for rows that open something. They are picked by direction in
  // ForwardArrow, so they never mirror on their own.
  static IconData get chevronRight =>
      pick(CupertinoIcons.chevron_right, Icons.chevron_right, fluent.FluentIcons.chevron_right);
  static IconData get chevronLeft =>
      pick(CupertinoIcons.chevron_left, Icons.chevron_left, fluent.FluentIcons.chevron_left);

  static IconData prayer(Prayer prayer) => switch (prayer) {
    Prayer.fajr => pick(CupertinoIcons.sunrise_fill, Icons.wb_twilight, fluent.FluentIcons.hazy_night),
    Prayer.dhuhr => pick(CupertinoIcons.sun_max_fill, Icons.wb_sunny, fluent.FluentIcons.sunny),
    Prayer.asr => pick(CupertinoIcons.sun_min_fill, Icons.light_mode_outlined, fluent.FluentIcons.brightness),
    Prayer.maghrib => pick(CupertinoIcons.sunset_fill, Icons.wb_twilight, fluent.FluentIcons.partly_cloudy_night),
    Prayer.isha => pick(CupertinoIcons.moon_stars_fill, Icons.nights_stay, fluent.FluentIcons.clear_night),
  };
}
