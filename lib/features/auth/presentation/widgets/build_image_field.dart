import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Tappable image-picker row (identity photos), restyled to the
/// app theme.
class BuildImageField extends StatelessWidget {
  const BuildImageField({
    super.key,
    required this.label,
    required this.fileName,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final String? fileName;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderMd,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border.all(
                color: hasError ? AppColors.error : context.theme.dividerColor,
              ),
              borderRadius: AppRadius.borderMd,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    fileName ?? '',
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: fileName == null ? AppColors.textHint : null,
                    ),
                  ),
                ),
                const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.textHint,
                ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }
}
