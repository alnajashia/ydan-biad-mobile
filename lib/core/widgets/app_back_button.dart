import 'package:flutter/material.dart';

/// Explicit back button for sub-screens (Ahmed, 2026-12-28):
/// AppBar's automatic leading only appears when the screen was
/// pushed, so a sub-screen shown any other way had no way back
/// visible. This always renders and pops when there is a route
/// to return to. The arrow flips with text direction, so in
/// Arabic it points right, toward where the user came from.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.onPressed,
    this.icon,
    this.enabled = true,
  });

  /// Defaults to popping the current route; screens with their
  /// own back walk (the shipment wizard) pass theirs. A null
  /// [onPressed] with [enabled] false renders disabled.
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon ?? Icons.arrow_back),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: !enabled
          ? null
          : onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
