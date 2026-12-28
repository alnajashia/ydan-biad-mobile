import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/shipment_draft.dart';
import '../widgets/home_delivery_prepaid_toggle.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 1 — بيانات المستلم. فرع التسليم (the branch the
/// recipient collects from, sent as `receiver_branch_id`) comes
/// from the live branches list (`GET /customer/reference/branches`)
/// — never a hard-coded list; loading / error-with-retry states
/// included. Fields auto-filled from a recipient lookup stay
/// editable.
class RecipientStep extends StatelessWidget {
  const RecipientStep({
    super.key,
    required this.draft,
    required this.nameController,
    required this.phoneController,
    required this.altPhoneController,
    required this.onBranchChanged,
    this.onPrepaidChanged,
    this.branches = const [],
    this.branchesLoading = false,
    this.branchesError,
    this.onRetryBranches,
  });

  final ShipmentDraft draft;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController altPhoneController;
  final ValueChanged<ReferenceBranch> onBranchChanged;

  /// «أدفع رسوم توصيل المستلم إلى منزله» toggle; null hides it
  /// (previews/tests that do not wire the draft).
  final ValueChanged<bool>? onPrepaidChanged;

  /// Live branches; empty while loading or when the list failed.
  final List<ReferenceBranch> branches;
  final bool branchesLoading;
  final String? branchesError;
  final VoidCallback? onRetryBranches;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final branchNames = branches.map((b) => b.name).toList();
    final branchValue = branchNames.contains(draft.pickupBranch)
        ? draft.pickupBranch
        : null;
    // Same-district rule (Ahmed, 2026-12-27): once the pickup
    // district is known (chosen in the pickup step, or the
    // registered district for saved-address / dropoff), the
    // branch in that district is marked and unchoosable, with
    // the reason written on the item itself. Returning here
    // after choosing pickup therefore shows the block at once.
    final pickupDistrictId = draft.effectivePickupDistrictId;
    bool isBlocked(ReferenceBranch branch) =>
        branch.isInDistrict(pickupDistrictId);
    final selectedBlocked =
        draft.deliveryBranchInPickupDistrict ||
        branches.any((b) => b.id == draft.pickupBranchId && isBlocked(b));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionHeader(
          icon: Icons.person_outline,
          title: context.l10n.wizStep1,
        ),
        const SizedBox(height: AppSpacing.xxl),
        AppTextField(
          label: context.l10n.fullNameLabel,
          controller: nameController,
          hint: 'محمد عبدالله عبدالمعين',
          prefixIcon: Icons.person_outline,
          validator: AppValidators.fullName,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: context.l10n.phoneLabel,
          controller: phoneController,
          hint: context.l10n.examplePhone,
          keyboardType: TextInputType.phone,
          prefixIcon: Icons.phone_outlined,
          validator: AppValidators.yemeniPhone,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: context.l10n.altPhone,
          controller: altPhoneController,
          hint: context.l10n.altPhoneOptional,
          keyboardType: TextInputType.phone,
          prefixIcon: Icons.phone_outlined,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? null
              : AppValidators.yemeniPhone(v),
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: AppSpacing.lg),
        // «فرع التسليم» is mandatory (Ahmed, 2026-12-27): starred
        // label, validator blocks the wizard, and the field stays
        // in the form while branches load / fail / come back empty
        // so validation can never pass without a chosen branch.
        Text(
          '${context.l10n.pickupBranch} *',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (branchesLoading)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (branchesError != null && branches.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    branchesError!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onRetryBranches,
                  child: Text(context.l10n.retryAction),
                ),
              ],
            ),
          )
        else if (branches.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'لا توجد فروع تسليم متاحة حالياً، حاول مجدداً',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onRetryBranches,
                  child: Text(context.l10n.retryAction),
                ),
              ],
            ),
          ),
        DropdownButtonFormField<String>(
          // Keyed so returning to this step (or the branches
          // arriving) rebuilds the field with the draft's branch
          // and the current same-district block applied.
          key: ValueKey(
            'delivery-branch-${draft.pickupBranchId}-'
            '$pickupDistrictId-${branches.length}',
          ),
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          initialValue: branchValue,
          hint: Text(context.l10n.chooseBranch),
          validator: (v) {
            if (v == null || v.isEmpty) return 'اختر فرع التسليم';
            if (selectedBlocked) {
              return sameDistrictDeliveryBranchMessage;
            }
            return null;
          },
          items: branches
              .map(
                (b) => DropdownMenuItem(
                  value: b.name,
                  enabled: !isBlocked(b),
                  child: Text(
                    isBlocked(b)
                        ? '${b.name} — في مديرية الاستلام نفسها، '
                              'لا يمكن اختياره'
                        : b.name,
                  ),
                ),
              )
              .toList(),
          onChanged: branches.isEmpty
              ? null
              : (v) {
                  if (v == null) return;
                  final branch = branches.where((b) => b.name == v).firstOrNull;
                  if (branch != null) onBranchChanged(branch);
                },
        ),
        if (selectedBlocked) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            sameDistrictDeliveryBranchMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        if (onPrepaidChanged != null) ...[
          const SizedBox(height: AppSpacing.lg),
          HomeDeliveryPrepaidToggle(
            value: draft.homeDeliveryPrepaidBySender,
            // The fee the sender would prepay: the chosen delivery
            // branch's resolved price (district, else city).
            feeAmount: branches
                .where((b) => b.id == draft.pickupBranchId)
                .firstOrNull
                ?.deliveryPrice,
            branchChosen: draft.pickupBranchId != null,
            onChanged: onPrepaidChanged!,
          ),
        ],
      ],
    );
  }
}
