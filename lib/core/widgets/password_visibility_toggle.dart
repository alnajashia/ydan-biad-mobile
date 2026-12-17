import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

/// The one shared eye toggle used by EVERY obscured field in the app
/// (login, registration, receipt code, and any future password /
/// change-password field): an [IconButton] flipping between
/// visibility / visibility_off with a localized tooltip.
///
/// Fields should not hand-roll this — `BuildInput(isPassword: true)`
/// and `AppTextField(isPassword: true)` embed it automatically.
class PasswordVisibilityToggle extends StatelessWidget {
  const PasswordVisibilityToggle({
    super.key,
    required this.obscured,
    required this.onToggle,
    this.showTooltip,
    this.hideTooltip,
  });

  /// True while the text is hidden (dots shown).
  final bool obscured;
  final VoidCallback onToggle;

  /// Optional tooltip overrides (e.g. «إظهار الرمز» for code fields);
  /// defaults to the localized show/hide-password strings.
  final String? showTooltip;
  final String? hideTooltip;

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final show =
        showTooltip ??
        l10n?.showPassword ??
        (isArabic ? 'إظهار كلمة المرور' : 'Show password');
    final hide =
        hideTooltip ??
        l10n?.hidePassword ??
        (isArabic ? 'إخفاء كلمة المرور' : 'Hide password');
    return IconButton(
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        color: obscured
            ? Theme.of(context).colorScheme.onSurfaceVariant
            : AppColors.primary,
      ),
      tooltip: obscured ? show : hide,
      onPressed: onToggle,
    );
  }
}
