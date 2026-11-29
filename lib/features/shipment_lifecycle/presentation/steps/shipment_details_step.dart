import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/shipment_draft.dart';
import '../widgets/shipment_detail_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 2 — تفاصيل الشحنة: نوع الطرد، الوصف، عدد العناصر،
/// قابل للكسر / مواد كيميائية، ومعلومة الأسعار من التصميم.
class ShipmentDetailsStep extends StatelessWidget {
  const ShipmentDetailsStep({
    super.key,
    required this.draft,
    required this.descriptionController,
    required this.onDraftChanged,
    required this.onShowPrices,
  });

  final ShipmentDraft draft;
  final TextEditingController descriptionController;
  final ValueChanged<ShipmentDraft> onDraftChanged;
  final VoidCallback onShowPrices;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionHeader(
          icon: Icons.inventory_2_outlined,
          title: 'تفاصيل الشحنة',
          trailing: IconButton(
            icon: const Icon(Icons.add_box, size: 26),
            onPressed: () {},
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Text('نوع الطرد', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (var i = 0; i < ParcelType.values.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ParcelTypeTile(
                  type: ParcelType.values[i],
                  selected: draft.parcelType == ParcelType.values[i],
                  onTap: () => onDraftChanged(
                    draft.copyWith(parcelType: ParcelType.values[i]),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        AppTextField(
          label: 'وصف محتوى الطرد',
          controller: descriptionController,
          hint: 'مثال: 2 أجهزة لابتوب',
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('عدد العناصر', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        QuantityStepper(
          value: draft.itemCount,
          onChanged: (v) => onDraftChanged(draft.copyWith(itemCount: v)),
        ),
        const SizedBox(height: AppSpacing.lg),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('قابل للكسر', style: theme.textTheme.bodyLarge),
          value: draft.isFragile,
          onChanged: (v) => onDraftChanged(draft.copyWith(isFragile: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('مواد كيميائية', style: theme.textTheme.bodyLarge),
          value: draft.hasChemicals,
          onChanged: (v) => onDraftChanged(draft.copyWith(hasChemicals: v)),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('الأسعار:', style: theme.textTheme.titleSmall),
        Text(
          'السعر من 1 كيلو جرام إلى 2 ب 200 من صنعاء لتعز',
          style: theme.textTheme.bodyMedium,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: onShowPrices,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'لمعرفة قائمة الأسعار',
              style: TextStyle(
                color: AppColors.primary,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
