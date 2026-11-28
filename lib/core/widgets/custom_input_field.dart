import 'package:flutter/material.dart';
import 'package:dahah/core/theme/app_colors.dart';
import 'package:dahah/core/theme/app_spacing.dart';

class CustomInputField extends StatelessWidget {
  const CustomInputField({
    super.key,
    required BuildContext context,
    required this.label,
    required this.controller,
    required this.hint,
    this.disabled = false,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
  });
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool disabled;
  final int maxLines;
  final TextInputType keyboardType;
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurface.withValues(alpha: 0.6),
            fontWeight: FontWeight.bold,
            fontFamily: 'Almarai',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          enabled: !disabled,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface.withValues(alpha: 0.6),
            fontFamily: 'Almarai',
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
              fontFamily: 'Almarai',
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            fillColor: disabled
                ? colorScheme.surface.withValues(alpha: 0.7)
                : colorScheme.surface.withValues(alpha: 0.6),
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(
                color: colorScheme.surface.withValues(alpha: 0.6),
                width: 1.2,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(
                color: AppColors.textSecondary.withOpacity(0.12),
                width: 1.2,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: const BorderSide(
                color: AppColors.brandBlue,
                width: 1.5,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(
                color: AppColors.textSecondary.withOpacity(0.04),
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
