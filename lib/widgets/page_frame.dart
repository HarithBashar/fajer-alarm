import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/ui_style.dart';
import 'controls.dart';

/// A scrolling page with the system's own kind of large title.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, this.action, this.canGoBack = false, required this.children});

  final String title;
  final Widget? action;

  /// Shows a back button, for pages pushed on top of a tab.
  final bool canGoBack;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final side = isDesktopUi ? 28.0 : (width > 700 ? (width - 660) / 2 : 16.0);
    return CustomScrollView(
      slivers: [
        // title
        switch (uiStyle) {
          UiStyle.ios => CupertinoSliverNavigationBar(
            largeTitle: Text(title, style: TextStyle(color: colors.text)),
            trailing: action,
            backgroundColor: colors.sky.first.withValues(alpha: .72),
            automaticBackgroundVisibility: true,
            border: null,
            automaticallyImplyLeading: canGoBack,
            transitionBetweenRoutes: false,
          ),
          UiStyle.android => SliverAppBar.medium(
            title: Text(title),
            actions: [?action, const SizedBox(width: 8)],
            automaticallyImplyLeading: canGoBack,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            foregroundColor: colors.text,
            pinned: false,
          ),
          UiStyle.macos || UiStyle.windows => SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(side, uiStyle == UiStyle.macos ? 34 : 24, side - 8, 10),
              child: Row(
                children: [
                  if (canGoBack) ...[const BackArrowButton(), const SizedBox(width: 8)],
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: uiStyle == UiStyle.windows ? 28 : 24,
                        fontWeight: uiStyle == UiStyle.windows ? FontWeight.w600 : FontWeight.w700,
                      ),
                    ),
                  ),
                  ?action,
                ],
              ),
            ),
          ),
        },

        // content
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, 8, side, MediaQuery.paddingOf(context).bottom + 28),
          sliver: SliverList.list(children: children),
        ),
      ],
    );
  }
}
