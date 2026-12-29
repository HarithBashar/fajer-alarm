import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tray_manager/tray_manager.dart' as tray;
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'l10n/strings.dart';
import 'services/app_services.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // The bundled font's license, listed with the libraries' licenses.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['IBM Plex Sans Arabic'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  app = await AppServices.load();
  runApp(const FajerApp());
  // Rings even while the first-launch welcome page is showing.
  app.ringing.start();
  if (Platform.isWindows || Platform.isMacOS) startDesktop(startHidden: args.contains('--hidden'));
}

/// On computers the app keeps running in the tray, because it rings itself.
tray.TrayIcon? trayIcon;

void startDesktop({required bool startHidden}) {
  final window = WindowManager.instance.getCurrent();
  if (window == null) return;
  window.minimumSize = const Size(760, 560).toNative();
  if (startHidden) window.hide();

  // Closing the window only hides it, so alarms keep working.
  window.addListener((event) {
    if (event is WindowCloseRequestedEvent) {
      event.request.cancel();
      window.hide();
    }
  });

  app.ringing.onDesktopRing = () {
    window.show();
    window.focus();
  };

  final strings = Strings(app.settings.effectiveLanguage);
  final menu = tray.Menu.create()!;
  final open = tray.MenuItem.createWithLabelAndType(strings.showWindow, tray.MenuItemType.normal)!;
  final quit = tray.MenuItem.createWithLabelAndType(strings.quit, tray.MenuItemType.normal)!;
  open.addListener((event) {
    if (event is tray.MenuItemClickedEvent) {
      window.show();
      window.focus();
    }
  });
  quit.addListener((event) {
    if (event is tray.MenuItemClickedEvent) exit(0);
  });
  menu
    ..addItem(open)
    ..addSeparator()
    ..addItem(quit);
  trayIcon = tray.TrayIcon.create()
    ?..icon = tray.ImageAsset.fromAsset(Platform.isWindows ? 'assets/icon/tray.ico' : 'assets/icon/tray_template.png')
    ..isIconTemplate = Platform.isMacOS
    ..setTooltip(strings.appName)
    ..setContextMenu(menu)
    ..setContextMenuTrigger(tray.ContextMenuTrigger.rightClicked)
    ..setVisible(true);
  trayIcon?.addListener((event) {
    if (event is tray.TrayIconClickedEvent) {
      window.show();
      window.focus();
    }
  });
}
