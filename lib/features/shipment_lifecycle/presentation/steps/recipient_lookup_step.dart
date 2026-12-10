import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../widgets/wizard_chrome.dart';

/// Step 1a — recipient phone lookup (spec §3.1): enter the
/// recipient's phone and search, or skip straight to the manual
/// recipient form. The search itself lives in the wizard screen;
/// this widget only collects the phone and reports the choice.
class RecipientLookupStep extends StatelessWidget {
  const RecipientLookupStep({
    super.key,
    required this.phoneController,
    required this.searching,
    required this.notFound,
    required this.onSearch,
    required this.onSkip,
  });

  final TextEditingController phoneController;
  final bool searching;
  final bool notFound;
  final VoidCallback onSearch;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionHeader(
          icon: Icons.person_search_outlined,
          title: context.l10n.recipientLookupTitle,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          context.l10n.recipientLookupHint,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: context.l10n.phoneLabel,
          controller: phoneController,
          hint: context.l10n.examplePhone,
          keyboardType: TextInputType.phone,
          prefixIcon: Icons.phone_outlined,
          validator: AppValidators.yemeniPhone,
          textInputAction: TextInputAction.search,
        ),
        if (notFound) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.warningTint(theme.brightness),
              borderRadius: AppRadius.borderMd,
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: isDark ? AppColors.warningLight : AppColors.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    context.l10n.recipientNotFound,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.warningLight
                          : AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: searching ? null : onSearch,
            icon: searching
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.search),
            label: Text(
              searching
                  ? context.l10n.recipientSearching
                  : context.l10n.recipientSearchButton,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: searching ? null : onSkip,
            child: Text(context.l10n.skip),
          ),
        ),
      ],
    );
  }
}
