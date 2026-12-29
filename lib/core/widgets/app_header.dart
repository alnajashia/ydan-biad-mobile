import 'package:flutter/material.dart';

import 'app_back_button.dart';

/// Ahmed's header rule (2026-12-29), applied to every screen:
/// the header is ONE row — back button at the start (the right
/// in Arabic RTL), the screen title centered, and a small
/// decorative icon at the far end (the left in RTL) only when
/// it fits; when the row is crowded the decorative icon is
/// removed instead of pushing the title off-center. The back
/// button never sits on its own row above the title.
///
/// [AppHeader] is the AppBar form for Scaffold screens;
/// [AppHeaderRow] is the same row for screens whose header
/// lives inside the body (wizard, terms, auth card, tab roots).
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.showBack = true,
    this.onBack,
    this.backIcon,
    this.decorativeIcon,
    this.actions = const [],
    this.backgroundColor,
  });

  final String title;

  /// Tab roots pass false; pushed screens keep the default so
  /// the way back is always visible.
  final bool showBack;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;
  final IconData? backIcon;

  /// Small decorative icon at the far end. Hidden when the
  /// screen is narrow or real [actions] already crowd the row.
  final IconData? decorativeIcon;

  /// Real actions, kept at the far end; the title stays
  /// centered in the same row.
  final List<Widget> actions;

  final Color? backgroundColor;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final showDecorative =
        decorativeIcon != null &&
        actions.isEmpty &&
        MediaQuery.sizeOf(context).width >= 380;
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: backgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: showBack
          ? AppBackButton(onPressed: onBack, icon: backIcon)
          : null,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        ...actions,
        if (showDecorative)
          SizedBox(width: 56, child: Icon(decorativeIcon, size: 20))
        // Balance the leading slot so the title is centered on
        // the screen, not merely in the space left beside it.
        else if (showBack && actions.isEmpty)
          const SizedBox(width: 56),
      ],
    );
  }
}

/// The same one-row header inside a screen body: a fixed-width
/// start slot for the back button, the centered title, and a
/// fixed-width end slot for a small decorative widget or a real
/// action. Equal slots keep the title truly centered.
class AppHeaderRow extends StatelessWidget {
  const AppHeaderRow({
    super.key,
    required this.title,
    this.showBack = true,
    this.onBack,
    this.backEnabled = true,
    this.backIcon,
    this.endWidget,
    this.endIsAction = false,
    this.titleStyle,
    this.titleMaxLines = 1,
  });

  final String title;
  final bool showBack;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;
  final bool backEnabled;
  final IconData? backIcon;

  /// Small decorative widget at the far end; dropped when the
  /// row is too narrow for it to fit beside the title.
  final Widget? endWidget;

  /// True when [endWidget] is a real action (the home bell):
  /// it stays even on narrow rows; only decoration is dropped.
  final bool endIsAction;

  final TextStyle? titleStyle;
  final int titleMaxLines;

  static const double _slot = 48;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final showEnd =
            endWidget != null && (endIsAction || constraints.maxWidth >= 340);
        return Row(
          children: [
            SizedBox(
              width: _slot,
              child: showBack
                  ? AppBackButton(
                      onPressed: onBack,
                      icon: backIcon,
                      enabled: backEnabled,
                    )
                  : null,
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: titleMaxLines,
                overflow: TextOverflow.ellipsis,
                style: titleStyle ?? theme.textTheme.headlineSmall,
              ),
            ),
            SizedBox(
              width: _slot,
              child: showEnd ? Center(child: endWidget) : null,
            ),
          ],
        );
      },
    );
  }
}
