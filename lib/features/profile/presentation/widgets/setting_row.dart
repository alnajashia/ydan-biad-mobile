import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// One tappable settings row on the profile screen.
class SettingsRow extends StatelessWidget {
  const SettingsRow({super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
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
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.primary,
                  size: 26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
