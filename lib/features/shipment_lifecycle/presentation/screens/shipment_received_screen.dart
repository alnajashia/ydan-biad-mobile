import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/shipment_outcome.dart';
import '../widgets/outcome_widgets.dart';

/// «استلام الشحنة» — success screen after the verification code:
/// summary, the branch confirmation code to hand to the branch
/// employee, and the order status box.
class ShipmentReceivedScreen extends StatelessWidget {
  const ShipmentReceivedScreen({
    super.key,
    this.outcome = const ShipmentOutcome(),
  });

  final ShipmentOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutcomeScaffold(
      title: 'استلام الشحنة',
      outcome: outcome,
      headline: 'تم استلام الشحنة بنجاح',
      subtitle: 'تم استلام ${outcome.parcelsCount} طرود من العميل',
      onFinish: () => Navigator.of(context).popUntil((r) => r.isFirst),
      children: [
        OutcomeSummaryCard(outcome: outcome),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            borderRadius: AppRadius.borderMd,
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.key_outlined,
                      color: AppColors.secondaryDark,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'رمز تأكيد التسليم للفرع',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          outcome.branchConfirmationCode,
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.copy_outlined,
                      color: AppColors.secondary,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: outcome.branchConfirmationCode),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(content: Text('تم نسخ الرمز')),
                          );
                      }
                    },
                  ),
                ],
              ),
              const Divider(height: AppSpacing.xl),
              Text(
                'اعط هذا الرمز لموظف الفرع عند تسليم الشحنة للفرع للتأكيد '
                'انك قمت بتسليم الشحنة',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('حالة الطلب', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.secondaryLight,
            borderRadius: AppRadius.borderMd,
            border: Border.all(color: AppColors.secondary),
          ),
          child: Text(
            'تم الاستلام من العميل',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.secondaryDark,
            ),
          ),
        ),
      ],
    );
  }
}
