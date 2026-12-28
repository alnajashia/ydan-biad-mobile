import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Auth dropdown field styled to match [BuildInput].
class BuildDropdown extends StatelessWidget {
  const BuildDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.hintText,
  });

  final String label;
  final List<String> items;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    OutlineInputBorder border(Color color, [double width = 1.2]) =>
        OutlineInputBorder(
          borderRadius: AppRadius.borderLg,
          borderSide: BorderSide(color: color, width: width),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          elevation: 0,
          initialValue: value,
          style: context.textTheme.bodyLarge,
          icon: const Icon(Icons.keyboard_arrow_down),
          hint: Text(
            hintText ?? '',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.textHint,
            ),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item, style: context.textTheme.bodyLarge),
                ),
              )
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: context.colors.surface,
            contentPadding: AppSpacing.fieldContentPadding,
            enabledBorder: border(
              hasError ? AppColors.error : context.colors.outline,
            ),
            focusedBorder: border(
              hasError ? AppColors.error : AppColors.primary,
              1.6,
            ),
            errorBorder: border(AppColors.error),
            focusedErrorBorder: border(AppColors.error, 1.6),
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
