import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// «ذكر / أنثى» as two large selectable cards: icon + label,
/// the chosen card highlighted with the brand-orange border
/// and tint (turquoise check badge), the other muted. Nothing
/// is selected until the user taps a card; the caller shows
/// «اختر الجنس» when a required selection is missing.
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
                  icon: Icons.male_rounded,
                  isSelected: value == Gender.male,
                  onTap: enabled ? () => onChanged(Gender.male) : () {},
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _GenderCard(
                  label: l10n.genderFemale,
                  icon: Icons.female_rounded,
                  isSelected: value == Gender.female,
                  onTap: enabled ? () => onChanged(Gender.female) : () {},
                ),
              ),
            ],
          ),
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
    final muted = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected
            ? AppColors.primaryTint(theme.brightness)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.borderLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderLg,
          child: Container(
            height: 96,
            decoration: BoxDecoration(
              borderRadius: AppRadius.borderLg,
              border: Border.all(
                color: isSelected ? AppColors.primary : theme.dividerColor,
                width: isSelected ? 2.2 : 1.2,
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 34,
                        color: isSelected ? AppColors.primary : muted,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isSelected
                              ? theme.colorScheme.onSurface
                              : muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  const PositionedDirectional(
                    top: AppSpacing.sm,
                    end: AppSpacing.sm,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: AppColors.secondary,
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: AppColors.white,
                      ),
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
