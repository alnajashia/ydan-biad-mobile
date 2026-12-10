import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// High-contrast status pill supporting all 8 customer journey stages
/// plus terminal states, adapting cleanly to both Light and Dark themes.
class ShipmentStatus extends StatelessWidget {
  const ShipmentStatus({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final (background, foreground) = switch (status) {
      'في الطريق' ||
      'On the way' ||
      'In transit' ||
      'عند المرسل' ||
      'At sender' ||
      'عند الموصل (مدينة المرسل)' ||
      'With pickup courier' ||
      'عند الموصل (مدينة المستلم)' ||
      'Out for delivery' => (
        AppColors.infoTint(brightness),
        isDark ? AppColors.infoLight : AppColors.info,
      ),
      'تم التسليم' ||
      'عند المتسلم' ||
      'عند المستلم' ||
      'Delivered' => (
        AppColors.successTint(brightness),
        isDark ? AppColors.successLight : AppColors.success,
      ),
      'قيد الانتظار' ||
      'انتظار' ||
      'Pending' ||
      'Waiting' ||
      'الفرع المصدر' ||
      'At source branch' ||
      'الفرع الوجهة' ||
      'At destination branch' ||
      'بانتظار التوصيل' ||
      'Awaiting delivery' => (
        AppColors.warningTint(brightness),
        isDark ? AppColors.warningLight : AppColors.warning,
      ),
      'مرفوض' ||
      'مرفوضة' ||
      'ملغاة' ||
      'Rejected' ||
      'Cancelled' => (
        AppColors.errorTint(brightness),
        isDark ? AppColors.errorLight : AppColors.error,
      ),
      _ => (
        theme.colorScheme.surfaceContainerLow,
        theme.colorScheme.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.borderPill,
      ),
      child: Text(
        status,
        style: theme.textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
