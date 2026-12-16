import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/shipment_draft.dart';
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
        Text(context.l10n.pickupBranch, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        if (branchesLoading)
          const Center(child: CircularProgressIndicator())
        else if (branchesError != null && branches.isEmpty)
          Row(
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
          )
        else
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            initialValue: branchValue,
            hint: Text(context.l10n.chooseBranch),
            items: branchNames
                .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              final branch = branches.where((b) => b.name == v).firstOrNull;
              if (branch != null) onBranchChanged(branch);
            },
          ),
      ],
    );
  }
}
