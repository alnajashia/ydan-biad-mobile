import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// «الموافقة على الشروط» — checkbox plus a sentence whose word
/// «الشروط» is an orange underlined link, as in the design.
class TermsRow extends StatelessWidget {
  const TermsRow({
    super.key,
    required this.accepted,
    required this.onChanged,
    this.errorText,
    this.onTermsTap,
  });

  final bool accepted;
  final ValueChanged<bool> onChanged;
  final String? errorText;
  final VoidCallback? onTermsTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Checkbox(value: accepted, onChanged: (v) => onChanged(v ?? false)),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: theme.textTheme.bodyLarge,
                  children: [
                    const TextSpan(text: 'الموافقة على '),
                    TextSpan(
                      text: 'الشروط',
                      style: const TextStyle(
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                      recognizer: TapGestureRecognizer()..onTap = onTermsTap,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (errorText != null)
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
