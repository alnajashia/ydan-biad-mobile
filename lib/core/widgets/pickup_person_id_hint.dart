import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Fixed notice under the «الشخص الموجود عند الاستلام» field:
/// the person present at pickup must carry the same name as the
/// one written on their ID card (Ahmed, 2026-12-23, item 4).
///
/// Shared by every surface that asks who will be present at
/// pickup — the create-shipment wizard's pickup step and the
/// edit-shipment screen — so the wording stays identical
/// everywhere. Flat brand tint only, no gradient, and always
/// visible: it never depends on a loading state.
class PickupPersonIdHint extends StatelessWidget {
  const PickupPersonIdHint({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.secondaryLight : AppColors.secondaryDark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.secondaryTint(theme.brightness),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
        borderRadius: AppRadius.borderMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.badge_outlined, size: 20, color: accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              context.l10n.pickupPersonIdHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: accent),
            ),
          ),
        ],
      ),
    );
  }
}
