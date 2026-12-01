import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_button.dart';

/// Card section header used by every wizard step:
/// an icon and a bold title («بيانات المستلم», «تفاصيل الشحنة»…).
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
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 17, color: AppColors.primary),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// The wizard's navigation row, as in every design screen:
/// solid orange primary («التالي» / «تأكيد الطلب») and the
/// turquoise-outlined «رجوع».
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
            // arrow_forward flips with text direction: it points
            // left (forward) in RTL and right in LTR.
            icon: Icons.arrow_forward,
            onPressed: onNext,
            isLoading: isLoading,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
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
