import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Colored pill for a shipment status label (Ahmed's widget, on
/// the app's status palette so it reads in both themes).
class ShipmentStatus extends StatelessWidget {
  const ShipmentStatus({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      'في الطريق' ||
      'On the way' ||
      'تم التسليم' ||
      'Delivered' => (AppColors.successLight, AppColors.success),
      'قيد الانتظار' ||
      'Pending' => (AppColors.warningLight, AppColors.warning),
      'مرفوض' || 'Rejected' => (AppColors.errorLight, AppColors.error),
      _ => (AppColors.surfaceMuted, AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.borderPill,
      ),
      child: Text(
        status,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
