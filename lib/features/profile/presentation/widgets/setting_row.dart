import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// One tappable settings row: leading icon in a soft brand
/// tile, title (+ optional subtitle/value), chevron. A null
/// [onTap] renders it disabled with a lock (pending lock).
/// [grouped] rows sit inside one shared card (no own border).
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.value,
    this.grouped = false,
  });

  final String title;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? subtitle;
  final String? value;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;
    final row = Material(
      color: AppColors.transparent,
      borderRadius: AppRadius.borderLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderLg,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint(Theme.of(context).brightness),
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: Icon(icon, size: 21, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.textTheme.titleMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  value!,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              Icon(
                enabled ? Icons.chevron_right : Icons.lock_outline,
                color: enabled
                    ? context.colors.onSurfaceVariant
                    : context.colors.onSurfaceVariant,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: grouped
          ? row
          : Container(
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: AppRadius.borderXl,
                border: Border.all(color: context.theme.dividerColor),
                boxShadow: isDark ? AppShadows.none : AppShadows.card,
              ),
              child: row,
            ),
    );
  }
}
