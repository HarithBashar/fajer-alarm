import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/alarm_sound.dart';
import '../services/app_services.dart';
import '../services/digits.dart';
import '../services/native_bridge.dart';
import '../services/sound_library.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/ui_style.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';

/// Lists every sound. With [selectedId] it is a picker that pops with the
/// chosen id; without it, it only manages the library.
class SoundsScreen extends StatefulWidget {
  const SoundsScreen({super.key, this.selectedId});

  final String? selectedId;

  @override
  State<SoundsScreen> createState() => _SoundsScreenState();
}

class _SoundsScreenState extends State<SoundsScreen> {
  late String? selected = widget.selectedId;
  bool isDragging = false;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final picking = widget.selectedId != null;
    return PanelPage(
      title: strings.sounds,
      action: picking ? strings.done : null,
      onAction: () => Navigator.pop(context, selected),
      child: DropTarget(
        onDragEntered: (_) => setState(() => isDragging = true),
        onDragExited: (_) => setState(() => isDragging = false),
        onDragDone: (details) {
          setState(() => isDragging = false);
          if (details.files.isNotEmpty) importFile(details.files.first.path);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            border: Border.all(color: isDragging ? colors.gold : Colors.transparent, width: 2),
            borderRadius: AppCard.radius,
          ),
          child: ListenableBuilder(
            listenable: app.sounds,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                // add
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: app.sounds.isImporting
                            ? Row(
                                key: const ValueKey('busy'),
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  switch (uiStyle) {
                                    UiStyle.windows => const fluent.ProgressRing(),
                                    UiStyle.android => const CircularProgressIndicator(),
                                    _ => const CupertinoActivityIndicator(),
                                  },
                                  const SizedBox(width: 12),
                                  Text(strings.importing, style: TextStyle(color: colors.text)),
                                ],
                              )
                            : PrimaryButton(
                                key: const ValueKey('add'),
                                label: strings.addSound,
                                icon: AppIcons.add,
                                onPressed: pickFile,
                              ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isDesktopUi ? strings.addSoundHintDesktop : strings.addSoundHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.dim, fontSize: 13, height: 1.5),
                      ),
                    ],
                  ),
                ),

                // groups
                for (final (title, list) in [
                  (strings.mySounds, app.sounds.userSounds),
                  (strings.fajrSounds, bundledSounds.where((s) => s.isFajr).toList()),
                  (strings.tones, bundledSounds.where((s) => !s.isFajr).toList()),
                ])
                  if (list.isNotEmpty) ...[
                    SectionTitle(title),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (i, sound) in list.indexed) ...[
                            if (i > 0) const RowDivider(),
                            Reveal(
                              key: ValueKey(sound.id),
                              index: i,
                              child: SoundRow(
                                sound: sound,
                                selected: sound.id == selected,
                                playing: app.sounds.playingId == sound.id,
                                onTap: () => setState(() {
                                  selected = picking ? sound.id : selected;
                                  app.sounds.togglePreview(sound, startMs: sound.clipStartMs);
                                }),
                                onEdit: sound.isUser ? () => editSound(sound) : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> pickFile() async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: mediaExtensions);
    final path = file?.path;
    if (path != null) await importFile(path);
  }

  Future<void> importFile(String path) async {
    final strings = Strings.of(context);
    try {
      final sound = await app.sounds.import(path);
      if (!mounted) return;
      setState(() => selected = widget.selectedId == null ? selected : sound.id);
      showMessage(context, strings.imported);
    } on ImportException catch (error) {
      if (mounted) showMessage(context, strings.importError(error.code));
    }
  }

  Future<void> editSound(AlarmSound sound) async {
    await app.sounds.stopPreview();
    if (!mounted) return;
    final deleted = await openPanel<bool>(context, height: 520, builder: (context) => SoundEditor(sound: sound));
    if (deleted ?? false) setState(() => selected = selected == sound.id ? bundledSounds.first.id : selected);
  }
}

class SoundRow extends StatelessWidget {
  const SoundRow({
    super.key,
    required this.sound,
    required this.selected,
    required this.playing,
    required this.onTap,
    this.onEdit,
  });

  final AlarmSound sound;
  final bool selected;
  final bool playing;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final seconds = sound.durationMs ~/ 1000;
    return AppRow(
      onTap: onTap,
      leading: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: settle,
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: playing ? colors.gold : colors.gold.withValues(alpha: .14),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
          child: Icon(
            playing ? AppIcons.stop : AppIcons.play,
            key: ValueKey(playing),
            size: 17,
            color: playing ? colors.onGold : colors.gold,
          ),
        ),
      ),
      title: sound.name(strings.language),
      subtitle: '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onEdit != null)
            AppIconButton(icon: AppIcons.edit, label: strings.rename, color: colors.dim, onPressed: onEdit),
          AnimatedScale(
            scale: selected ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            child: Icon(AppIcons.check, color: colors.gold),
          ),
        ],
      ),
    );
  }
}

/// Rename a user sound, choose its iPhone part, or delete it.
class SoundEditor extends StatefulWidget {
  const SoundEditor({super.key, required this.sound});

  final AlarmSound sound;

  @override
  State<SoundEditor> createState() => _SoundEditorState();
}

class _SoundEditorState extends State<SoundEditor> {
  late final TextEditingController name = TextEditingController(text: widget.sound.nameAr);
  late int clipStart = widget.sound.clipStartMs;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final longest = widget.sound.durationMs - 30000;
    return PanelPage(
      title: strings.rename,
      action: strings.save,
      onAction: save,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // name
          switch (uiStyle) {
            UiStyle.ios || UiStyle.macos => CupertinoTextField(
              controller: name,
              padding: const EdgeInsets.all(14),
              style: TextStyle(color: colors.text),
              inputFormatters: [WesternDigitsFormatter()],
            ),
            UiStyle.android => TextField(
              controller: name,
              inputFormatters: [WesternDigitsFormatter()],
              decoration: InputDecoration(labelText: strings.label, border: const OutlineInputBorder()),
            ),
            UiStyle.windows => fluent.TextBox(controller: name, inputFormatters: [WesternDigitsFormatter()]),
          },

          // iPhone part
          if (Platform.isIOS && longest > 0) ...[
            SectionTitle(strings.clipStart),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.clipHint, style: TextStyle(color: colors.dim, fontSize: 13)),
                  AppSlider(
                    value: clipStart.clamp(0, longest).toDouble(),
                    max: longest.toDouble(),
                    onChanged: (value) => setState(() => clipStart = value.round()),
                  ),
                  Text(
                    '${clipStart ~/ 60000}:${'${clipStart ~/ 1000 % 60}'.padLeft(2, '0')}',
                    style: TextStyle(color: colors.gold),
                  ),
                  QuietButton(
                    label: strings.tryIt,
                    onPressed: () => app.sounds.togglePreview(widget.sound, startMs: clipStart),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),

          // delete
          Center(
            child: QuietButton(label: strings.delete, color: colors.danger, onPressed: delete),
          ),
        ],
      ),
    );
  }

  Future<void> save() async {
    final text = name.text.trim();
    await app.sounds.update(
      widget.sound.copyWith(name: text.isEmpty ? widget.sound.nameAr : text, clipStartMs: clipStart),
    );
    await app.alarms.reschedule();
    if (mounted) Navigator.pop(context, false);
  }

  Future<void> delete() async {
    final strings = Strings.of(context);
    if (!await confirm(context, title: '${strings.delete} ${widget.sound.nameAr}؟', action: strings.delete)) return;
    await app.sounds.remove(widget.sound);
    // Alarms that used it fall back to the first sound.
    for (final alarm in app.alarms.alarms.where((a) => a.soundId == widget.sound.id)) {
      await app.alarms.save(alarm.copyWith(soundId: bundledSounds.first.id));
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    app.sounds.stopPreview();
    name.dispose();
    super.dispose();
  }
}
