import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/shipment_draft.dart';
import '../labels.dart';
import '../widgets/pickup_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 4 — مراجعة الطلب قبل التأكيد.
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
        WizardSectionHeader(
          icon: Icons.assignment_outlined,
          title: context.l10n.reviewOrder,
        ),
        const Divider(height: AppSpacing.xxl),
        ReviewRow(label: context.l10n.revRecipient, value: draft.recipientName),
        ReviewRow(label: context.l10n.revPhone, value: draft.recipientPhone),
        ReviewRow(label: context.l10n.revGovernorate, value: draft.governorate),
        ReviewRow(
          label: context.l10n.revDeliveryAddress,
          value: draft.pickupAddress,
        ),
        ReviewRow(
          label: context.l10n.revParcels,
          value: '${draft.totalParcels}',
        ),
        ReviewRow(
          label: context.l10n.revPickupType,
          value: draft.pickupMethod.reviewLabelFor(context.l10n),
        ),
        ReviewRow(
          label: context.l10n.revAppointment,
          value: '$dateLabel\n${draft.pickupSlot.labelFor(context.l10n)}',
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l10n.revResponsibility,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primary),
        ),
      ],
    );
  }
}
