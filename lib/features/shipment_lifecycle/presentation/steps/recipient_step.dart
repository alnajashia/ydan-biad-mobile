import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/shipment_draft.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 1 — بيانات المستلم (كما في التصميم الأول).
class RecipientStep extends StatelessWidget {
  const RecipientStep({
    super.key,
    required this.draft,
    required this.nameController,
    required this.phoneController,
    required this.altPhoneController,
    required this.onBranchChanged,
  });

  final ShipmentDraft draft;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController altPhoneController;
  final ValueChanged<String> onBranchChanged;

  static const branches = [
    'فرع تعز - المدينة',
    'فرع صنعاء - حدة',
    'فرع عدن - المنصورة',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          initialValue: draft.pickupBranch,
          items: branches
              .map((b) => DropdownMenuItem(value: b, child: Text(b)))
              .toList(),
          onChanged: (v) {
            if (v != null) onBranchChanged(v);
          },
        ),
      ],
    );
  }
}
