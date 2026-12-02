import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Tappable image-picker row for identity verification photos.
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
        Text(label, style: context.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderLg,
          child: Container(
            width: double.infinity,
            padding: AppSpacing.fieldContentPadding,
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border.all(
                color: hasError ? AppColors.error : context.colors.outline,
                width: 1.2,
              ),
              borderRadius: AppRadius.borderLg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    fileName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodyLarge?.copyWith(
                      color: fileName == null ? AppColors.textHint : null,
                    ),
                  ),
                ),
                Icon(
                  Icons.photo_camera_outlined,
                  color: fileName == null
                      ? context.colors.onSurfaceVariant
                      : AppColors.primary,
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
