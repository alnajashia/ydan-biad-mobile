import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// One tappable settings row on the profile screen. A null
/// [onTap] renders it disabled (pending-activation lock).
class SettingsRow extends StatelessWidget {
  const SettingsRow({super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: context.theme.dividerColor),
          boxShadow: isDark ? AppShadows.none : AppShadows.card,
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: AppRadius.borderLg,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.borderLg,
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, style: context.textTheme.titleMedium),
                  ),
                  Icon(
                    enabled ? Icons.chevron_right : Icons.lock_outline,
                    color: enabled
                        ? AppColors.primary
                        : context.colors.onSurfaceVariant,
                    size: 26,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
