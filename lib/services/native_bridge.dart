import 'dart:io';

import 'package:flutter/services.dart';

/// An alarm that is ringing right now, as reported by the system side.
class RingingAlarm {
  const RingingAlarm({
    required this.alarmId,
    required this.title,
    required this.body,
    required this.challenge,
    required this.soundId,
    this.playInApp = false,
  });

  final int alarmId;
  final String title;
  final String body;
  final bool challenge;
  final String soundId;

  /// True when the app has to play the sound, because no system service does.
  final bool playInApp;

  factory RingingAlarm.fromMap(Map<dynamic, dynamic> map) => RingingAlarm(
    alarmId: map['alarmId'] as int,
    title: map['title'] as String,
    body: map['body'] as String,
    challenge: map['challenge'] as bool,
    soundId: map['soundId'] as String,
    playInApp: map['playInApp'] as bool? ?? false,
  );
}

class ImportException implements Exception {
  const ImportException(this.code);

  /// `too_long`, `no_audio` or `failed`.
  final String code;
}

/// The single door to the Kotlin and Swift code.
class NativeBridge {
  NativeBridge() {
    if (hasNative) channel.setMethodCallHandler(handleCall);
  }

  static const channel = MethodChannel('fajer_alarm/native');
  static const headingChannel = EventChannel('fajer_alarm/heading');

  void Function(RingingAlarm?)? onRinging;
  void Function()? onShared;

  bool get hasNative => Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  bool get hasAlarms => Platform.isAndroid || Platform.isIOS;

  Future<void> handleCall(MethodCall call) async {
    switch (call.method) {
      case 'ringing':
        final map = call.arguments as Map<dynamic, dynamic>?;
        onRinging?.call(map == null ? null : RingingAlarm.fromMap(map));
      case 'shared':
        onShared?.call();
    }
  }

  /// Replaces everything the system has scheduled for this app.
  Future<void> setAlarms(List<Map<String, Object?>> alarms) async {
    if (hasAlarms) await channel.invokeMethod<void>('setAlarms', alarms);
  }

  Future<RingingAlarm?> getRinging() async {
    if (!hasAlarms) return null;
    final map = await channel.invokeMapMethod<dynamic, dynamic>('getRinging');
    return map == null ? null : RingingAlarm.fromMap(map);
  }

  Future<void> stopRinging() async {
    if (hasAlarms) await channel.invokeMethod<void>('stopRinging');
  }

  /// Hands the home screen widgets what they show: the coming prayer times
  /// and alarms, so they stay right while the app is closed.
  Future<void> updateWidgets(Map<String, Object?> data) async {
    if (hasAlarms) await channel.invokeMethod<void>('updateWidgets', data);
  }

  /// Every permission the alarm needs, and whether it is granted.
  Future<Map<String, bool>> permissions() async {
    if (!hasAlarms) return {};
    return await channel.invokeMapMethod<String, bool>('permissions') ?? {};
  }

  Future<void> requestPermission(String name) async {
    if (hasAlarms) await channel.invokeMethod<void>('requestPermission', name);
  }

  /// Saves the audio of [source] as an m4a file at [target] and returns its
  /// length in milliseconds.
  Future<int> importMedia(String source, String target) async {
    try {
      final length = await channel.invokeMethod<int>('importMedia', {'source': source, 'target': target});
      return length!;
    } on PlatformException catch (error) {
      throw ImportException(error.code);
    }
  }

  /// Files received from the share sheet that were not imported yet.
  Future<List<String>> takeShared() async {
    if (!hasAlarms) return [];
    return await channel.invokeListMethod<String>('takeShared') ?? [];
  }

  /// Degrees from magnetic north, for as long as someone listens.
  Stream<double> heading() => headingChannel.receiveBroadcastStream().map((value) => (value as num).toDouble());
}
