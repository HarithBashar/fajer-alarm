import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../models/alarm_sound.dart';
import 'json_store.dart';
import 'native_bridge.dart';

const int maxSoundMs = 10 * 60 * 1000;

const List<String> mediaExtensions = [
  'mp3', 'm4a', 'aac', 'wav', 'ogg', 'opus', 'flac', 'amr', 'caf', //
  'mp4', 'mov', 'm4v', '3gp', 'mkv', 'webm', 'avi',
];

/// The built-in sounds plus everything the user added.
class SoundLibrary extends ChangeNotifier {
  SoundLibrary(this.store, this.native);

  final JsonStore store;
  final NativeBridge native;
  final AudioPlayer preview = AudioPlayer();
  List<AlarmSound> userSounds = [];
  String? playingId;
  bool isImporting = false;

  List<AlarmSound> get all => [...bundledSounds, ...userSounds];
  Directory get folder => Directory(p.join(store.folder.path, 'sounds'));

  AlarmSound byId(String id) => all.firstWhere((s) => s.id == id, orElse: () => bundledSounds.first);

  String pathOf(AlarmSound sound) => p.join(folder.path, sound.file);

  Source sourceOf(AlarmSound sound) =>
      sound.isUser ? DeviceFileSource(pathOf(sound)) : AssetSource(sound.asset!.replaceFirst('assets/', ''));

  Future<void> load() async {
    await folder.create(recursive: true);
    final json = await store.read('sounds') as List<dynamic>?;
    userSounds = [for (final item in json ?? []) AlarmSound.fromJson(item as Map<String, dynamic>)];
    preview.onPlayerComplete.listen((_) => stopPreview());
  }

  /// Adds an audio or video file. Videos are saved as audio only.
  Future<AlarmSound> import(String source) async {
    isImporting = true;
    notifyListeners();
    final id = 'user_${DateTime.now().microsecondsSinceEpoch}';
    // Windows plays the audio of a video file directly, so it is kept as is.
    final extension = native.hasNative ? '.m4a' : p.extension(source);
    final target = p.join(folder.path, '$id$extension');
    try {
      final int length;
      if (native.hasNative) {
        length = await native.importMedia(source, target);
      } else {
        length = await measure(source);
        if (length > maxSoundMs) throw const ImportException('too_long');
        await File(source).copy(target);
      }
      final name = p.basenameWithoutExtension(source);
      final sound = AlarmSound(id: id, nameAr: name, nameEn: name, durationMs: length, file: p.basename(target));
      userSounds = [...userSounds, sound];
      await save();
      return sound;
    } on ImportException {
      final leftover = File(target);
      if (await leftover.exists()) await leftover.delete();
      rethrow;
    } finally {
      isImporting = false;
      notifyListeners();
    }
  }

  Future<int> measure(String path) async {
    final player = AudioPlayer();
    try {
      await player.setSource(DeviceFileSource(path));
      final length = await player.getDuration();
      if (length == null || length == Duration.zero) throw const ImportException('no_audio');
      return length.inMilliseconds;
    } on ImportException {
      rethrow;
    } catch (_) {
      throw const ImportException('failed');
    } finally {
      await player.dispose();
    }
  }

  Future<void> update(AlarmSound sound) {
    userSounds = [for (final s in userSounds) s.id == sound.id ? sound : s];
    return save();
  }

  Future<void> remove(AlarmSound sound) async {
    if (playingId == sound.id) await stopPreview();
    userSounds = userSounds.where((s) => s.id != sound.id).toList();
    await save();
    final file = File(pathOf(sound));
    if (await file.exists()) await file.delete();
  }

  Future<void> togglePreview(AlarmSound sound, {int startMs = 0}) async {
    if (playingId == sound.id) return stopPreview();
    playingId = sound.id;
    notifyListeners();
    await preview.stop();
    await preview.play(sourceOf(sound), position: Duration(milliseconds: startMs));
  }

  Future<void> stopPreview() async {
    if (playingId == null) return;
    playingId = null;
    notifyListeners();
    await preview.stop();
  }

  Future<void> save() {
    notifyListeners();
    return store.write('sounds', [for (final s in userSounds) s.toJson()]);
  }
}
