import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/shipment_draft.dart';
import '../widgets/pickup_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 5 في ترقيم التصميم — مراجعة الطلب قبل التأكيد.
class ReviewStep extends StatelessWidget {
  const ReviewStep({super.key, required this.draft, required this.dateLabel});

  final ShipmentDraft draft;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WizardSectionHeader(
          icon: Icons.assignment_outlined,
          title: 'مراجعة الطلب',
        ),
        const Divider(height: AppSpacing.xxl),
        ReviewRow(label: 'المستلم', value: draft.recipientName),
        ReviewRow(label: 'الجوال', value: draft.recipientPhone),
        ReviewRow(label: 'المحافظة', value: draft.governorate),
        ReviewRow(label: 'عنوان التسليم', value: draft.pickupAddress),
        ReviewRow(label: 'الطرود', value: '${draft.itemCount}'),
        ReviewRow(label: 'نوع الاستلام', value: draft.pickupMethod.reviewLabel),
        ReviewRow(
          label: 'الموعد',
          value: '$dateLabel\n${draft.pickupSlot.label}',
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'أنت مسؤول عن صحة جميع البيانات التي أدخلتها قبل تأكيد الطلب.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primary),
        ),
      ],
    );
  }
}
