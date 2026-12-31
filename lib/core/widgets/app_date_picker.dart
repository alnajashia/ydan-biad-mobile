import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// The app's single themed date picker — use this instead of a raw
/// [showDatePicker] everywhere (identity expiry, shipment pickup,
/// edit shipment, …) so every calendar looks the same: flat brand
/// orange (no gradients), Almarai, rounded dialog, RTL-aware through
/// the ambient locale/direction, and text scaling clamped so a large
/// system font cannot strand OK/Cancel far below the calendar.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  bool Function(DateTime day)? selectableDayPredicate,
  String? helpText,
}) {
  final base = Theme.of(context);
  final isDark = base.brightness == Brightness.dark;
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    selectableDayPredicate: selectableDayPredicate,
    helpText: helpText,
    builder: (context, child) {
      final themed = base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          surface: isDark ? AppColors.surfaceDark : AppColors.surface,
          onSurface: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
        ),
        textTheme: base.textTheme.apply(fontFamily: AppTextStyles.fontFamily),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surface,
          surfaceTintColor: AppColors.transparent,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderXxl),
          headerBackgroundColor: AppColors.primary,
          headerForegroundColor: AppColors.onPrimary,
          headerHeadlineStyle: base.textTheme.headlineSmall?.copyWith(
            fontFamily: AppTextStyles.fontFamily,
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w800,
          ),
          headerHelpStyle: base.textTheme.labelLarge?.copyWith(
            fontFamily: AppTextStyles.fontFamily,
            color: AppColors.onPrimary,
          ),
          weekdayStyle: base.textTheme.labelMedium?.copyWith(
            fontFamily: AppTextStyles.fontFamily,
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
          dayStyle: base.textTheme.bodyMedium?.copyWith(
            fontFamily: AppTextStyles.fontFamily,
          ),
          todayForegroundColor: const WidgetStatePropertyAll(AppColors.primary),
          todayBorder: const BorderSide(color: AppColors.primary, width: 1.4),
          // Extra bottom padding lifts OK/Cancel a little away from
          // the dialog's bottom edge (Ahmed, 2026-12-31) while the
          // tap target still reaches the edge.
          cancelButtonStyle: TextButton.styleFrom(
            foregroundColor: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondary,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            textStyle: base.textTheme.labelLarge?.copyWith(
              fontFamily: AppTextStyles.fontFamily,
            ),
          ),
          confirmButtonStyle: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            textStyle: base.textTheme.labelLarge?.copyWith(
              fontFamily: AppTextStyles.fontFamily,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
      return Theme(
        data: themed,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.0,
          child: child!,
        ),
      );
    },
  );
}
