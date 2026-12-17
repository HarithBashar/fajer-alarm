import 'dart:io';

/// The design language used on this device.
enum UiStyle { ios, android, macos, windows }

/// Run with `--dart-define=UI=windows` (or ios, android, macos) to preview
/// another system's design while developing.
const String uiOverride = String.fromEnvironment('UI');

final UiStyle uiStyle = detectUiStyle();

bool get isDesktopUi => uiStyle == UiStyle.macos || uiStyle == UiStyle.windows;
bool get isAppleUi => uiStyle == UiStyle.ios || uiStyle == UiStyle.macos;

/// True when the app itself has to ring, because the system has no alarm API.
bool get ringsInApp => Platform.isMacOS || Platform.isWindows || Platform.isLinux;

UiStyle detectUiStyle() {
  for (final style in UiStyle.values) {
    if (style.name == uiOverride) return style;
  }
  if (Platform.isIOS) return UiStyle.ios;
  if (Platform.isMacOS) return UiStyle.macos;
  if (Platform.isWindows) return UiStyle.windows;
  return UiStyle.android;
}
