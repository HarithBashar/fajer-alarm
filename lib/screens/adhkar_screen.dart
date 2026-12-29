import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/dhikr.dart';
import '../services/app_services.dart';
import '../services/settings_service.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page_frame.dart';
import 'tasbih_screen.dart';

/// The three lists of adhkar with today's progress and their reminders.
class AdhkarScreen extends StatelessWidget {
  const AdhkarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([app.adhkar, app.settings, app.tasbih]),
      builder: (context, _) => PageFrame(
        title: strings.adhkar,
        children: [
          // tasbih
          Reveal(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Pressable(
                onTap: () => openTasbih(context),
                child: AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            center: Alignment(-.35, -.4),
                            colors: [Colors.white, Color(0xFFF1EDE4), Color(0xFFC9C1B4)],
                            stops: [0, .55, 1],
                          ),
                          boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3))],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.tasbihOpen,
                              style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              app.tasbih.count == 0
                                  ? strings.tasbihOpenHint
                                  : '${app.tasbih.count} · ${strings.strands}: ${app.tasbih.strands}',
                              style: TextStyle(color: colors.dim, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      ForwardArrow(size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // categories
          for (final (i, category) in DhikrCategory.values.indexed)
            Reveal(
              index: i + 1,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Pressable(
                  onTap: () => openCategory(context, category),
                  child: AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        ProgressRing(value: app.adhkar.progress(category), icon: AppIcons.adhkar),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.dhikrCategory(category),
                                style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                strings.readOf(
                                  app.adhkar.lists[category]!.where((d) => app.adhkar.isDone(category, d)).length,
                                  app.adhkar.lists[category]!.length,
                                ),
                                style: TextStyle(color: colors.dim, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        ForwardArrow(size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // reminders
          SectionTitle(strings.reminders),
          Reveal(
            index: 3,
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final (i, category) in DhikrCategory.values.indexed) ...[
                    if (i > 0) const RowDivider(),
                    ReminderRow(category: category, reminder: app.settings.reminders[category]!),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static void openTasbih(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, _) => const TasbihScreen(),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 1.08, end: 1.0).animate(CurvedAnimation(parent: animation, curve: settle)),
            child: child,
          ),
        ),
      ),
    );
  }

  static void openCategory(BuildContext context, DhikrCategory category) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (context, animation, _) => DhikrListScreen(category: category),
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: settle, reverseCurve: Curves.easeInCubic);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class ReminderRow extends StatelessWidget {
  const ReminderRow({super.key, required this.category, required this.reminder});

  final DhikrCategory category;
  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final clock = ClockText(reminder.hour * 60 + reminder.minute, strings);
    return AppRow(
      leading: Icon(AppIcons.bell, color: colors.gold, size: 20),
      title: strings.dhikrCategory(category),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Pressable(
            onTap: () => changeTime(context),
            semanticLabel: '${strings.time} ${clock.toString()}',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colors.text.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(clock.toString(), style: TextStyle(color: colors.text, fontSize: 15)),
            ),
          ),
          const SizedBox(width: 10),
          AppSwitch(
            value: reminder.enabled,
            label: strings.dhikrCategory(category),
            onChanged: (value) => toggle(value),
          ),
        ],
      ),
    );
  }

  Future<void> toggle(bool enabled) async {
    if (enabled && !await app.reminders.requestPermission()) return;
    app.settings.setReminder(category, reminder.copyWith(enabled: enabled));
    await app.reminders.sync();
  }

  Future<void> changeTime(BuildContext context) async {
    final time = await pickTime(context, TimeOfDay(hour: reminder.hour, minute: reminder.minute));
    if (time == null) return;
    app.settings.setReminder(category, reminder.copyWith(hour: time.hour, minute: time.minute));
    await app.reminders.sync();
  }
}

/// One list of adhkar. Tapping a card counts one reading.
class DhikrListScreen extends StatelessWidget {
  const DhikrListScreen({super.key, required this.category});

  final DhikrCategory category;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.sky.first,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors.sky),
        ),
        child: ListenableBuilder(
          listenable: app.adhkar,
          builder: (context, _) {
            final list = app.adhkar.lists[category]!;
            final progress = app.adhkar.progress(category);
            return SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                    child: Row(
                      children: [
                        AppIconButton(
                          icon: AppIcons.close,
                          label: strings.done,
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text(
                            strings.dhikrCategory(category),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                        ),
                        AppIconButton(
                          icon: AppIcons.restart,
                          label: strings.readAgain,
                          onPressed: () => app.adhkar.reset(category),
                        ),
                      ],
                    ),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: progress),
                    duration: const Duration(milliseconds: 600),
                    curve: settle,
                    builder: (context, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 3,
                      color: colors.gold,
                      backgroundColor: colors.cardLine,
                    ),
                  ),

                  // texts
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.paddingOf(context).bottom + 24),
                      itemCount: list.length + 1,
                      itemBuilder: (context, i) {
                        if (i == list.length) {
                          return AnimatedOpacity(
                            opacity: progress == 1 ? 1 : 0,
                            duration: const Duration(milliseconds: 600),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                strings.adhkarDone,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: colors.gold, fontSize: 18, fontWeight: FontWeight.w600),
                              ),
                            ),
                          );
                        }
                        final dhikr = list[i];
                        return Reveal(
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: DhikrCard(
                              dhikr: dhikr,
                              read: app.adhkar.readCount(category, dhikr),
                              showEvening: category == DhikrCategory.evening,
                              onTap: () => app.adhkar.tap(category, dhikr),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class DhikrCard extends StatelessWidget {
  const DhikrCard({super.key, required this.dhikr, required this.read, required this.showEvening, required this.onTap});

  final Dhikr dhikr;
  final int read;
  final bool showEvening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final colors = AppColors.of(context);
    final done = read >= dhikr.count;
    final evening = showEvening && dhikr.evening.isNotEmpty;
    return Pressable(
      onTap: onTap,
      scale: .985,
      semanticLabel: '${dhikr.text} ${strings.readOf(read, dhikr.count)}',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 500),
        opacity: done ? .55 : 1,
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // evening wording first, then the source text
                if (evening) ...[
                  Text(
                    strings.eveningWording,
                    style: TextStyle(color: colors.gold, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  for (final line in dhikr.evening) Text(line, style: naskh.copyWith(color: colors.text)),
                  const SizedBox(height: 8),
                  Container(height: .7, color: colors.cardLine),
                  const SizedBox(height: 8),
                ],
                Text(
                  dhikr.text,
                  style: naskh.copyWith(color: evening ? colors.dim : colors.text, fontSize: evening ? 18 : 21),
                ),
                const SizedBox(height: 10),

                // note and counter
                Row(
                  children: [
                    Expanded(
                      child: Text(dhikr.note, style: TextStyle(color: colors.dim, fontSize: 13)),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: settle,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: done ? colors.green : colors.gold.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: done
                          ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                          : RollingText(
                              '$read/${dhikr.count}',
                              style: TextStyle(color: colors.gold, fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.icon});

  final double value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      width: 50,
      height: 50,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: const Duration(milliseconds: 1000),
            curve: settle,
            builder: (context, v, _) => CircularProgressIndicator(
              value: v,
              strokeWidth: 3.5,
              strokeCap: StrokeCap.round,
              color: value == 1 ? colors.green : colors.gold,
              backgroundColor: colors.cardLine,
            ),
          ),
          Icon(icon, color: value == 1 ? colors.green : colors.gold, size: 20),
        ],
      ),
    );
  }
}
