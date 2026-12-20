import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, turquoise, text }

/// The app's primary/secondary button:
/// [primary] solid brand orange, [secondary] teal outline,
/// [turquoise] solid teal, [text] plain text action.
/// Shows a spinner and disables itself while [isLoading].
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    this.height = 52,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    this.height = 52,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.turquoise({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    this.height = 52,
  }) : variant = AppButtonVariant.turquoise;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final double height;

  bool get _iconAtEnd =>
      icon == Icons.arrow_forward ||
      icon == Icons.arrow_forward_rounded ||
      icon == Icons.chevron_right;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final child = isLoading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: variant == AppButtonVariant.secondary
                  ? AppColors.secondary
                  : AppColors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Directional icons sit on the side they point to:
              // «التالي»'s forward arrow goes at the END of the
              // label (left in Arabic, pointing left; right in
              // English, pointing right), «رجوع»'s back arrow at
              // the START. A forward arrow before the label in RTL
              // sat on the right pointing back across the text.
              if (icon != null && !_iconAtEnd) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (icon != null && _iconAtEnd) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(icon, size: 20),
              ],
            ],
          );

    final size = Size(expanded ? double.infinity : 0, height);
    // While loading the button is disabled too, but it must keep
    // its brand colour so «جارٍ الحفظ» never looks like the grey
    // «nothing to save yet» state.
    final loadingBg = isLoading
        ? (variant == AppButtonVariant.turquoise
              ? AppColors.secondary
              : AppColors.primary)
        : null;
    final button = switch (variant) {
      AppButtonVariant.primary => ElevatedButton(
        onPressed: effectiveOnPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: size,
          disabledBackgroundColor: loadingBg,
          disabledForegroundColor: isLoading ? AppColors.white : null,
        ),
        child: child,
      ),
      AppButtonVariant.turquoise => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          minimumSize: size,
          disabledBackgroundColor: loadingBg,
          disabledForegroundColor: isLoading ? AppColors.white : null,
        ),
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: OutlinedButton.styleFrom(minimumSize: size),
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: effectiveOnPressed,
        child: child,
      ),
    };
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
