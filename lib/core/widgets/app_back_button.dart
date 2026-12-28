import 'package:flutter/material.dart';

/// Explicit back button for sub-screens (Ahmed, 2026-12-28):
/// AppBar's automatic leading only appears when the screen was
/// pushed, so a sub-screen shown any other way had no way back
/// visible. This always renders and pops when there is a route
/// to return to. The arrow flips with text direction, so in
/// Arabic it points right, toward where the user came from.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}
