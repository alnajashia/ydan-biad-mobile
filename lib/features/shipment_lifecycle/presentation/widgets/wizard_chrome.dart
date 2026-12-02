import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';

/// Card section header used by every wizard step.
class WizardSectionHeader extends StatelessWidget {
  const WizardSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primaryTint(theme.brightness),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// The wizard's navigation row: solid brand orange primary («التالي» /
/// «تأكيد الطلب») and teal-outlined «رجوع».
class WizardNavButtons extends StatelessWidget {
  const WizardNavButtons({
    super.key,
    required this.nextLabel,
    required this.onNext,
    required this.onBack,
    this.isLoading = false,
  });

  final String nextLabel;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppButton(
            label: nextLabel,
            icon: Icons.arrow_forward,
            onPressed: onNext,
            isLoading: isLoading,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppButton.secondary(
            label: context.l10n.back,
            icon: Icons.arrow_back,
            onPressed: onBack,
          ),
        ),
      ],
    );
  }
}
