import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// One tappable settings row on the profile screen (Ahmed's row,
/// on the theme surface so it stays readable in dark mode).
class SettingsRow extends StatelessWidget {
  const SettingsRow({super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: AppRadius.borderMd,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderMd,
        child: Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            border: Border.all(color: context.theme.dividerColor),
            borderRadius: AppRadius.borderMd,
          ),
          child: Row(
            children: [
              Expanded(child: Text(title, style: context.textTheme.bodyLarge)),
              // chevron_right has matchTextDirection: it points
              // right in LTR and flips to point left in RTL —
              // "forward" in both languages, with no manual flip.
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
