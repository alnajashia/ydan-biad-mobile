import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/parcel.dart';
import '../widgets/shipment_detail_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 2 — تفاصيل الشحنة: قائمة طرود. زر «+» بجانب العنوان يضيف
/// طرداً جديداً بنفس البنية، وكل بطاقة طرد مستقلة بنوعها ووصفها
/// وعدد عناصرها. الضغط على بلاطة «أخرى» يفتح قائمة الأنواع الكاملة.
class ShipmentDetailsStep extends StatelessWidget {
  const ShipmentDetailsStep({
    super.key,
    required this.parcels,
    required this.onAddParcel,
    required this.onParcelChanged,
    required this.onRemoveParcel,
    required this.onShowPrices,
  });

  final List<Parcel> parcels;
  final VoidCallback onAddParcel;
  final void Function(int index, Parcel parcel) onParcelChanged;
  final ValueChanged<int> onRemoveParcel;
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
          trailing: Tooltip(
            message: 'إضافة طرد جديد',
            child: InkWell(
              onTap: onAddParcel,
              borderRadius: AppRadius.borderMd,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  borderRadius: AppRadius.borderMd,
                ),
                child: const Icon(Icons.add, color: AppColors.white),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (var i = 0; i < parcels.length; i++) ...[
          if (i > 0) const Divider(height: AppSpacing.xxl),
          ParcelCard(
            key: ValueKey(parcels[i].id),
            parcel: parcels[i],
            index: i,
            canRemove: parcels.length > 1,
            onChanged: (p) => onParcelChanged(i, p),
            onRemove: () => onRemoveParcel(i),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                const Text(
                  'لمعرفة قائمة الأسعار',
                  style: TextStyle(
                    color: AppColors.primary,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// بطاقة طرد واحد: النوع (3 بلاطات رئيسية + «أخرى» تفتح القائمة
/// الكاملة)، الوصف، عدد العناصر، قابل للكسر / مواد كيميائية.
class ParcelCard extends StatefulWidget {
  const ParcelCard({
    super.key,
    required this.parcel,
    required this.index,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  final Parcel parcel;
  final int index;
  final bool canRemove;
  final ValueChanged<Parcel> onChanged;
  final VoidCallback onRemove;

  @override
  State<ParcelCard> createState() => _ParcelCardState();
}

class _ParcelCardState extends State<ParcelCard> {
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    _description = TextEditingController(text: widget.parcel.description);
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Parcel get _parcel => widget.parcel;

  /// The 4th tile shows the chosen extra type, or «أخرى» itself.
  ParcelType get _fourthTileType => ParcelType.mainTypes.contains(_parcel.type)
      ? ParcelType.other
      : _parcel.type;

  Future<void> _openAllTypes() async {
    final picked = await showModalBottomSheet<ParcelType>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AllTypesSheet(current: _parcel.type),
    );
    if (picked != null) {
      widget.onChanged(_parcel.copyWith(type: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tiles = [...ParcelType.mainTypes, _fourthTileType];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.canRemove) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'طرد ${widget.index + 1}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'حذف الطرد',
                onPressed: widget.onRemove,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text('نوع الطرد', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ParcelTypeTile(
                  type: tiles[i],
                  selected: _parcel.type == tiles[i],
                  onTap: () {
                    if (tiles[i] == ParcelType.other) {
                      _openAllTypes();
                    } else {
                      widget.onChanged(_parcel.copyWith(type: tiles[i]));
                    }
                  },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'وصف محتوى الطرد',
          controller: _description,
          hint: 'مثال: 2 أجهزة لابتوب',
          onChanged: (v) => widget.onChanged(_parcel.copyWith(description: v)),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('عدد العناصر', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        QuantityStepper(
          value: _parcel.itemCount,
          onChanged: (v) => widget.onChanged(_parcel.copyWith(itemCount: v)),
        ),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('قابل للكسر', style: theme.textTheme.bodyLarge),
          value: _parcel.isFragile,
          onChanged: (v) => widget.onChanged(_parcel.copyWith(isFragile: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('مواد كيميائية', style: theme.textTheme.bodyLarge),
          value: _parcel.hasChemicals,
          onChanged: (v) => widget.onChanged(_parcel.copyWith(hasChemicals: v)),
        ),
      ],
    );
  }
}

/// قائمة الأنواع الكاملة — تظهر عند الضغط على «أخرى».
class _AllTypesSheet extends StatelessWidget {
  const _AllTypesSheet({required this.current});

  final ParcelType current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('كل أنواع الطرود', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.lg),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.82,
              children: [
                for (final type in ParcelType.values)
                  ParcelTypeTile(
                    type: type,
                    selected: type == current,
                    onTap: () => Navigator.of(context).pop(type),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
