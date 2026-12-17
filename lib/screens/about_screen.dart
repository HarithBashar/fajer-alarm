import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page_frame.dart';

const String developerSite = 'https://harithx.dev';
const String developerGitHub = 'https://github.com/HarithBashar';
const String sourceRepository = 'https://github.com/HarithBashar/fajer-alarm';

/// The app, its version, its developer, and how it treats the user's data.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  PackageInfo? info;

  @override
  void initState() {
    super.initState();
    loadVersion();
  }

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
        child: PageFrame(
          title: strings.about,
          canGoBack: true,
          children: [
            // app
            Reveal(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [BoxShadow(color: colors.gold.withValues(alpha: .35), blurRadius: 40)],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Image.asset('assets/icon/app_icon_rounded.png', width: 96, height: 96),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      strings.appName,
                      style: TextStyle(color: colors.text, fontSize: 26, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    AnimatedOpacity(
                      opacity: info == null ? 0 : 1,
                      duration: const Duration(milliseconds: 400),
                      child: Text(
                        strings.version(info?.version ?? '', info?.buildNumber ?? ''),
                        style: TextStyle(color: colors.dim, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // developer
            SectionTitle(strings.developer),
            Reveal(
              index: 1,
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFF0C766), Color(0xFFB87D12)],
                              ),
                            ),
                            child: const Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                'HB',
                                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.developerName,
                                  style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(strings.developerRole, style: TextStyle(color: colors.dim, fontSize: 14)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const RowDivider(),
                    AppRow(
                      title: strings.website,
                      subtitle: 'harithX.dev',
                      trailing: const ForwardArrow(),
                      onTap: () => open(developerSite),
                    ),
                    const RowDivider(),
                    AppRow(
                      title: 'GitHub',
                      subtitle: '@HarithBashar',
                      trailing: const ForwardArrow(),
                      onTap: () => open(developerGitHub),
                    ),
                  ],
                ),
              ),
            ),

            // project
            SectionTitle(strings.project),
            Reveal(
              index: 2,
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    AppRow(
                      title: strings.sourceCode,
                      subtitle: 'github.com/HarithBashar/fajer-alarm',
                      trailing: const ForwardArrow(),
                      onTap: () => open(sourceRepository),
                    ),
                    const RowDivider(),
                    AppRow(
                      title: strings.license,
                      trailing: Text('MIT', style: TextStyle(color: colors.dim)),
                    ),
                    const RowDivider(),
                    AppRow(title: strings.openSourceLicenses, trailing: const ForwardArrow(), onTap: showLicenses),
                  ],
                ),
              ),
            ),

            // privacy
            SectionTitle(strings.privacy),
            Reveal(
              index: 3,
              child: AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline_rounded, color: colors.green, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(strings.privacyBody, style: TextStyle(color: colors.text, fontSize: 14, height: 1.6)),
                    ),
                  ],
                ),
              ),
            ),

            // acknowledgements
            SectionTitle(strings.acknowledgements),
            Reveal(
              index: 4,
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    AppRow(
                      leading: Icon(AppIcons.adhkar, color: colors.gold, size: 20),
                      title: strings.adhkarSource,
                    ),
                    const RowDivider(),
                    AppRow(
                      leading: Icon(AppIcons.prayer(.fajr), color: colors.gold, size: 20),
                      title: strings.timesSource,
                    ),
                  ],
                ),
              ),
            ),

            // footer
            Reveal(
              index: 5,
              child: Padding(
                padding: const EdgeInsets.only(top: 30, bottom: 8),
                child: Column(
                  children: [
                    Text(
                      strings.madeIn,
                      style: TextStyle(color: colors.gold, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text('© 2026 Harith Bashar', style: TextStyle(color: colors.dim, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> loadVersion() async {
    final result = await PackageInfo.fromPlatform();
    if (mounted) setState(() => info = result);
  }

  Future<void> open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  void showLicenses() {
    final strings = Strings.of(context);
    showLicensePage(
      context: context,
      applicationName: strings.appName,
      applicationVersion: info?.version,
      applicationIcon: Padding(
        padding: const EdgeInsets.all(12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset('assets/icon/app_icon_rounded.png', width: 56, height: 56),
        ),
      ),
      applicationLegalese: '© 2026 Harith Bashar',
    );
  }
}
