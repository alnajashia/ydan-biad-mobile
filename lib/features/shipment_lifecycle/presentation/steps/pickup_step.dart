import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/shipment_draft.dart';
import '../widgets/pickup_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 3 — الاستلام والموعد: طريقة الاستلام، بيانات الاستلام،
/// الموقع على الخريطة، التاريخ والفترة الزمنية.
class PickupStep extends StatelessWidget {
  const PickupStep({
    super.key,
    required this.draft,
    required this.personController,
    required this.addressController,
    required this.noteController,
    required this.dateController,
    required this.onDraftChanged,
    required this.onPickDate,
    required this.onPickLocation,
  });

  final ShipmentDraft draft;
  final TextEditingController personController;
  final TextEditingController addressController;
  final TextEditingController noteController;
  final TextEditingController dateController;
  final ValueChanged<ShipmentDraft> onDraftChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WizardSectionHeader(
          icon: Icons.local_shipping_outlined,
          title: 'استلام الطرد من المرسل',
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'سيتم إرسال وسيلة نقل إلى العنوان الذي سيتم تسجيله',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.secondaryDark,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final method in PickupMethod.values)
          PickupMethodOption(
            method: method,
            selected: draft.pickupMethod == method,
            onTap: () => onDraftChanged(draft.copyWith(pickupMethod: method)),
          ),
        const SizedBox(height: AppSpacing.xl),
        Text('بيانات الاستلام', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'الشخص الموجود عند الاستلام',
          controller: personController,
          hint: 'محمد عبدالله عبدالمعين',
          prefixIcon: Icons.person_outline,
          validator: AppValidators.fullName,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'العنوان بالتفصيل',
          controller: addressController,
          hint: 'مثال: سوق العاصمة',
          prefixIcon: Icons.location_on_outlined,
          validator: (v) =>
              AppValidators.required(v, field: 'العنوان بالتفصيل'),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.lg),
        MapPlaceholder(
          onPickLocation: onPickLocation,
          latitude: draft.pickupLatitude,
          longitude: draft.pickupLongitude,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'التاريخ المطلوب للاستلام',
          controller: dateController,
          readOnly: true,
          onTap: onPickDate,
          suffixIcon: const Icon(Icons.calendar_month_outlined),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('الفترة الزمنية المناسبة', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var i = 0; i < PickupTimeSlot.values.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TimeSlotChip(
                  slot: PickupTimeSlot.values[i],
                  selected: draft.pickupSlot == PickupTimeSlot.values[i],
                  onTap: () => onDraftChanged(
                    draft.copyWith(pickupSlot: PickupTimeSlot.values[i]),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'إضافة (اختياري)',
          controller: noteController,
          hint: 'مثال: 2 أجهزة لابتوب',
        ),
      ],
    );
  }
}
