import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../l10n/strings.dart';
import '../models/alarm.dart';
import '../theme/ui_style.dart';
import 'alarm_service.dart';
import 'native_bridge.dart';

/// Knows whether an alarm is ringing. On phones the system rings; on computers
/// this class watches the clock and plays the sound itself.
class RingingService extends ChangeNotifier {
  RingingService(this.alarms);

  final AlarmService alarms;
  final AudioPlayer player = AudioPlayer();
  RingingAlarm? current;
  Timer? clock;
  Timer? limit;
  DateTime lastCheck = DateTime.now();

  /// Brings the window to the front on computers.
  void Function()? onDesktopRing;

  Future<void> start() async {
    alarms.native.onRinging = show;
    if (ringsInApp) clock = Timer.periodic(const Duration(seconds: 1), (_) => checkClock());
    await refresh();
  }

  /// Asks the system side what is ringing, for example after the app opens.
  Future<void> refresh() async => show(await alarms.native.getRinging());

  Future<void> show(RingingAlarm? ringing) async {
    if (ringing == null) {
      // The system side stopped (from the notification), so close the screen.
      if (current != null && !current!.playInApp) await finish();
      return;
    }
    if (current?.alarmId == ringing.alarmId) return;
    await alarms.sounds.stopPreview();
    current = ringing;
    notifyListeners();
    if (ringing.playInApp) await play(ringing.soundId);
  }

  void checkClock() {
    final now = DateTime.now();
    // Ten minutes of tolerance covers a computer that woke up slightly late.
    final from = now.difference(lastCheck).inMinutes >= 10 ? now.subtract(const Duration(minutes: 10)) : lastCheck;
    lastCheck = now;
    for (final ring in alarms.planned) {
      if (ring.at.isAfter(now)) break;
      if (ring.at.isAfter(from)) {
        ringInApp(ring.alarm);
        break;
      }
    }
  }

  Future<void> ringInApp(Alarm alarm) async {
    final payload = alarms.payload(alarm, Strings(alarms.settings.effectiveLanguage));
    onDesktopRing?.call();
    await show(RingingAlarm.fromMap({...payload, 'playInApp': true}));
  }

  Future<void> play(String soundId) async {
    final sound = alarms.sounds.byId(soundId);
    await player.setReleaseMode(ReleaseMode.loop);
    if (!ringsInApp) {
      await player.setAudioContext(AudioContext(iOS: AudioContextIOS(category: AVAudioSessionCategory.playback)));
    }
    await player.play(alarms.sounds.sourceOf(sound));
    limit = Timer(const Duration(minutes: 15), stop);
  }

  /// Stops the sound for good, after the user finished the stop screen.
  Future<void> stop() async {
    await alarms.native.stopRinging();
    await finish();
  }

  Future<void> finish() async {
    limit?.cancel();
    current = null;
    notifyListeners();
    await player.stop();
    await alarms.reschedule();
  }

  @override
  void dispose() {
    clock?.cancel();
    limit?.cancel();
    player.dispose();
    super.dispose();
  }
}
