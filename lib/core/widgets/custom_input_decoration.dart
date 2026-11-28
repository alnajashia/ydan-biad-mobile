import 'package:flutter/material.dart';
import 'package:dahah/core/theme/app_colors.dart';
import 'package:dahah/core/theme/app_spacing.dart';

InputDecoration inputDecoration(
  BuildContext context, {
  required String label,
  required String hint,
  required IconData icon,
  Widget? suffixIcon,
  required double horizontalPadding,
  required double verticalPadding,
  double fontSize = 16,
  double iconSize = 24,
  Color? iconColor,
}) {
  final colorScheme = Theme.of(context).colorScheme;

  return InputDecoration(
    label: Text(
      label,
      style: TextStyle(fontSize: fontSize, fontFamily: 'Almarai'),
    ),
    hintText: hint,
    labelStyle: const TextStyle(
      color: AppColors.textSecondary,
      fontFamily: 'Almarai',
    ),
    hintStyle: TextStyle(
      color: AppColors.textSecondary.withOpacity(0.5),
      fontFamily: 'Almarai',
    ),
    prefixIcon: Icon(
      icon,
      color: iconColor ?? AppColors.brandBlue,
      size: iconSize,
    ),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: colorScheme.surface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: BorderSide(color: AppColors.textSecondary.withOpacity(0.15)),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: BorderSide(color: AppColors.textSecondary.withOpacity(0.05)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: BorderSide(color: AppColors.textSecondary.withOpacity(0.15)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: const BorderSide(color: AppColors.brandBlue, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: const BorderSide(color: AppColors.errorRed),
    ),
    contentPadding: EdgeInsets.symmetric(
      horizontal: horizontalPadding,
      vertical: verticalPadding,
    ),
  );
}
