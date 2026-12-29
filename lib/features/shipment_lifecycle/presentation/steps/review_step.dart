import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/info_explanation.dart';
import '../../domain/entities/shipment_draft.dart';
import '../labels.dart';
import '../widgets/pickup_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 4 — مراجعة الطلب قبل التأكيد.
///
/// Shows the source city (pickup city, or the sender's registered
/// city for saved-address pickup and branch dropoff) and the
/// destination city (the receiver branch's city) with the hint
/// that the price is calculated from these two cities — Ahmed,
/// 2026-12-16. Branch dropoff has no appointment row.
class ReviewStep extends StatelessWidget {
  const ReviewStep({
    super.key,
    required this.draft,
    required this.dateLabel,
    this.destinationCityName,
  });

  final ShipmentDraft draft;
  final String dateLabel;

  /// The receiver branch's city, resolved from the live branches
  /// list; falls back to the governorate derived from its name.
  final String? destinationCityName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDropOff = draft.pickupMethod == PickupMethod.dropOffAtBranch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionHeader(
          icon: Icons.assignment_outlined,
          title: context.l10n.reviewOrder,
          // Price-cities explanation behind the info icon on
          // the left of the header, never as text under the rows.
          trailing: InfoExplanationButton(
            title: context.l10n.finalPrice,
            body: context.l10n.revPriceCitiesHint,
          ),
        ),
        const Divider(height: AppSpacing.xxl),
        ReviewRow(label: context.l10n.revRecipient, value: draft.recipientName),
        ReviewRow(label: context.l10n.revPhone, value: draft.recipientPhone),
        ReviewRow(label: context.l10n.revGovernorate, value: draft.governorate),
        if (draft.homeDeliveryPrepaidBySender)
          ReviewRow(
            label: context.l10n.homeDeliveryFeeLabel,
            value: context.l10n.homeDeliveryPaidBySender,
          ),
        if (!isDropOff)
          ReviewRow(
            label: context.l10n.revDeliveryAddress,
            value: draft.pickupAddress,
          ),
        // Pre-receipt: no sender branch, no weight, no price yet.
        ReviewRow(
          label: context.l10n.senderBranch,
          value: context.l10n.senderBranchPending,
        ),
        ReviewRow(
          label: context.l10n.totalWeight,
          value: context.l10n.weightPending,
        ),
        ReviewRow(
          label: context.l10n.finalPrice,
          value: context.l10n.pricePending,
        ),
        ReviewRow(
          label: context.l10n.revParcels,
          value: '${draft.totalParcels}',
        ),
        ReviewRow(
          label: context.l10n.revPickupType,
          value: draft.pickupMethod.reviewLabelFor(context.l10n),
        ),
        if (!isDropOff)
          ReviewRow(label: context.l10n.revAppointment, value: dateLabel),
        const Divider(height: AppSpacing.xxl),
        ReviewRow(
          label: context.l10n.revSourceCity,
          value: draft.sourceCityName ?? '',
        ),
        ReviewRow(
          label: context.l10n.revDestinationCity,
          value: destinationCityName ?? draft.governorate,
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
