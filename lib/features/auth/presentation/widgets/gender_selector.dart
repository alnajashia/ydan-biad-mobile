import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// «ذكر / أنثى» as two selectable cards in the style Ahmed
/// picked: the label at the top, the male/female symbol in
/// white inside a filled circle at the bottom corner —
/// brand orange on the chosen card, grey on the other —
/// a thick brand-orange border on the chosen card and a
/// light border on the other. No check badge, no third
/// option. Nothing is selected until the user taps a card;
/// the caller shows «اختر الجنس» when a required selection
/// is missing.
///
/// Shared by registration and any other customer gender
/// selector (profile is read-only today).
class GenderSelector extends StatelessWidget {
  const GenderSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.enabled = true,
  });

  final Gender? value;
  final ValueChanged<Gender> onChanged;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _GenderCard(
                  label: l10n.genderMale,
                  icon: Icons.male,
                  isSelected: value == Gender.male,
                  onTap: enabled ? () => onChanged(Gender.male) : () {},
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _GenderCard(
                  label: l10n.genderFemale,
                  icon: Icons.female,
                  isSelected: value == Gender.female,
                  onTap: enabled ? () => onChanged(Gender.female) : () {},
                ),
              ),
            ],
          ),
          if (value == Gender.female) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'يتوفر فريق نسائي للتحقق',
                  style: context.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              errorText!,
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GenderCard extends StatelessWidget {
  const _GenderCard({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderLg,
          child: Container(
            height: 118,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.borderLg,
              border: Border.all(
                color: isSelected ? AppColors.primary : theme.dividerColor,
                width: isSelected ? 3 : 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                Align(
                  alignment: AlignmentDirectional.bottomEnd,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? AppColors.primary
                          : (isDark
                                ? const Color(0xFF6B7280)
                                : const Color(0xFF9AA3B2)),
                    ),
                    child: Icon(icon, size: 24, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
