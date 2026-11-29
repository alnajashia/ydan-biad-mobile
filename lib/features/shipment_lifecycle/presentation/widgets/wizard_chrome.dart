import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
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
        Icon(icon, size: 26),
        const SizedBox(width: AppSpacing.sm),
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
            onPressed: onNext,
            isLoading: isLoading,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: AppButton.secondary(label: 'رجوع', onPressed: onBack),
        ),
      ],
    );
  }
}
