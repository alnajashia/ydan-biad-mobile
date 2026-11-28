import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_spacing.dart';

/// ذكر / إنثى as two checkbox options, exactly like the design —
/// but mutually exclusive, because the backend stores one enum value.
class GenderSelector extends StatelessWidget {
  const GenderSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.errorText,
  });

  final Gender? selected;
  final ValueChanged<Gender> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final gender in Gender.values) ...[
              Expanded(
                child: InkWell(
                  borderRadius: AppRadius.borderSm,
                  onTap: () => onChanged(gender),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: selected == gender,
                        onChanged: (_) => onChanged(gender),
                      ),
                      Text(gender.label, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
