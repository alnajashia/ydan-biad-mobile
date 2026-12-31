import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// High-contrast status pill for Ahmed's 9 shipment statuses,
/// adapting cleanly to both Light and Dark themes.
class ShipmentStatus extends StatelessWidget {
  const ShipmentStatus({super.key, required this.status, this.statusCode});

  final String status;

  /// Backend status code: the pill colour follows the code, so
  /// a backend-renamed label never loses its colour. The label
  /// text itself comes from the reference payload.
  final String? statusCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final (background, foreground) = switch (statusCode ?? status) {
      'awaiting_pickup' ||
      'to_source_branch' ||
      'in_transit' ||
      'out_for_delivery' => (
        AppColors.infoTint(brightness),
        isDark ? AppColors.infoLight : AppColors.info,
      ),
      'delivered' => (
        AppColors.successTint(brightness),
        isDark ? AppColors.successLight : AppColors.success,
      ),
      'at_source_branch' || 'at_destination_branch' || 'on_hold' => (
        AppColors.warningTint(brightness),
        isDark ? AppColors.warningLight : AppColors.warning,
      ),
      'cancelled' => (
        AppColors.errorTint(brightness),
        isDark ? AppColors.errorLight : AppColors.error,
      ),
      // Ahmed's 9 status labels (Arabic + English).
      'عند المرسل' ||
      'With the sender' ||
      'في طريقها إلى فرع الإرسال' ||
      'On its way to the source branch' ||
      'في طريقها إلى فرع التسليم' ||
      'On the way to the destination branch' ||
      'في طريقها إلى المستلم' ||
      'On its way to the recipient' => (
        AppColors.infoTint(brightness),
        isDark ? AppColors.infoLight : AppColors.info,
      ),
      'تم التسليم' || 'Delivered' => (
        AppColors.successTint(brightness),
        isDark ? AppColors.successLight : AppColors.success,
      ),
      'في فرع الإرسال' ||
      'At the source branch' ||
      'في فرع التسليم' ||
      'At the destination branch' ||
      'معلقة' ||
      'On hold' => (
        AppColors.warningTint(brightness),
        isDark ? AppColors.warningLight : AppColors.warning,
      ),
      'ملغاة' || 'Cancelled' => (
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
        softWrap: true,
        style: theme.textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
