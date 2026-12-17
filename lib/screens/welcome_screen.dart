import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/ui_style.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/sky.dart';

/// Shown on the very first launch: the app greets the user and asks which
/// language to use.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with TickerProviderStateMixin {
  late final AnimationController rise;
  late final AnimationController twinkle;
  late String language = app.settings.effectiveLanguage;

  @override
  void initState() {
    super.initState();
    rise = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
    twinkle = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings(language);
    final moon = CurvedAnimation(
      parent: rise,
      curve: const Interval(0, .7, curve: settle),
    );
    return Material(
      type: MaterialType.transparency,
      child: Directionality(
        textDirection: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF040817), Color(0xFF111F49), Color(0xFF3A2D57)],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // stars
              CustomPaint(painter: StarsPainter(twinkle, count: 60, fade: .7)),

              // content
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                      child: Column(
                        children: [
                          const Spacer(),

                          // app icon rising with a glow
                          AnimatedBuilder(
                            animation: moon,
                            builder: (context, child) => Opacity(
                              opacity: moon.value.clamp(0, 1),
                              child: Transform.translate(offset: Offset(0, 40 * (1 - moon.value)), child: child),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: const [BoxShadow(color: Color(0x66E8C274), blurRadius: 60, spreadRadius: 4)],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: Image.asset('assets/icon/app_icon_rounded.png', width: 112, height: 112),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),

                          // name and line, cross-fading with the language
                          Reveal(
                            index: 6,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              child: Column(
                                key: ValueKey(language),
                                children: [
                                  Text(
                                    strings.appName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    strings.welcomeLine,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Color(0xFFC9CFE4), fontSize: 16, height: 1.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),

                          // language choice
                          Reveal(
                            index: 9,
                            child: Text(
                              '${Strings('ar').chooseLanguage} · ${Strings('en').chooseLanguage}',
                              style: const TextStyle(
                                color: Color(0xFFE8C274),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (final (i, (code, name, sample)) in [
                            ('ar', 'العربية', 'السلام عليكم'),
                            ('en', 'English', 'Peace be upon you'),
                          ].indexed)
                            Reveal(
                              index: 10 + i,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: LanguageCard(
                                  name: name,
                                  sample: sample,
                                  selected: language == code,
                                  onTap: () => setState(() => language = code),
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(strings.languageHint, style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 13)),
                          const SizedBox(height: 24),

                          // continue
                          Reveal(
                            index: 13,
                            child: SizedBox(
                              width: double.infinity,
                              child: PrimaryButton(label: strings.start, onPressed: finish),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> finish() async {
    app.settings.finishWelcome(language);
    await app.alarms.reschedule();
  }

  @override
  void dispose() {
    rise.dispose();
    twinkle.dispose();
    super.dispose();
  }
}

class LanguageCard extends StatelessWidget {
  const LanguageCard({
    super.key,
    required this.name,
    required this.sample,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String sample;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFE8C274);
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: name,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: settle,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? gold.withValues(alpha: .16) : Colors.white.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(isDesktopUi ? 12 : 20),
          border: Border.all(color: selected ? gold : Colors.white.withValues(alpha: .14), width: selected ? 1.6 : 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(sample, style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 14)),
                ],
              ),
            ),
            AnimatedScale(
              scale: selected ? 1 : 0,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(color: gold, shape: BoxShape.circle),
                child: Icon(AppIcons.check, size: 17, color: AppColors.night.onGold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
