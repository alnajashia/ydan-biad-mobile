import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../labels.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/parcel.dart';
import '../widgets/shipment_detail_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 2 — تفاصيل الشحنة: الطرود كأقسام قابلة للطي (أكورديون).
/// كل طرد له ترويسة دائمة الظهور (رقمه + نوعه + سهم فتح/إغلاق)،
/// والضغط عليها يُظهر بياناته أو يخفيها — فلا تتراكم البطاقات مفتوحة
/// مهما كثرت الطرود. زر «+» بجانب العنوان يضيف طرداً جديداً
/// ويفتحه مباشرة.
class ShipmentDetailsStep extends StatefulWidget {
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
  State<ShipmentDetailsStep> createState() => _ShipmentDetailsStepState();
}

class _ShipmentDetailsStepState extends State<ShipmentDetailsStep> {
  int _expandedIndex = 0;

  @override
  void didUpdateWidget(ShipmentDetailsStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.parcels.length > oldWidget.parcels.length) {
      // A parcel was just added — open it so the user fills it in.
      _expandedIndex = widget.parcels.length - 1;
    } else if (_expandedIndex >= widget.parcels.length) {
      _expandedIndex = widget.parcels.length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionHeader(
          icon: Icons.inventory_2_outlined,
          title: context.l10n.wizStep2,
          trailing: Tooltip(
            message: context.l10n.addParcel,
            child: InkWell(
              onTap: widget.onAddParcel,
              borderRadius: AppRadius.borderMd,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: AppRadius.borderMd,
                ),
                child: const Icon(Icons.add, color: AppColors.white),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (var i = 0; i < widget.parcels.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          _ParcelAccordion(
            key: ValueKey(widget.parcels[i].id),
            parcel: widget.parcels[i],
            index: i,
            expanded: i == _expandedIndex,
            canRemove: widget.parcels.length > 1,
            onToggle: () =>
                setState(() => _expandedIndex = i == _expandedIndex ? -1 : i),
            onChanged: (p) => widget.onParcelChanged(i, p),
            onRemove: () => widget.onRemoveParcel(i),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(context.l10n.pricesPrefix, style: theme.textTheme.titleSmall),
        Text(context.l10n.pricesDialogBody, style: theme.textTheme.bodyMedium),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: widget.onShowPrices,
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
                Text(
                  context.l10n.seePriceList,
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

/// قسم طرد واحد في الأكورديون: ترويسة (رقم الطرد + نوعه + سهم)
/// وجسم يظهر عند الفتح فقط.
class _ParcelAccordion extends StatelessWidget {
  const _ParcelAccordion({
    super.key,
    required this.parcel,
    required this.index,
    required this.expanded,
    required this.canRemove,
    required this.onToggle,
    required this.onChanged,
    required this.onRemove,
  });

  final Parcel parcel;
  final int index;
  final bool expanded;
  final bool canRemove;
  final VoidCallback onToggle;
  final ValueChanged<Parcel> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: AppRadius.borderLg,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.parcelNumber(index + 1),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    parcel.type.labelFor(context.l10n),
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (canRemove)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      tooltip: context.l10n.removeParcel,
                      visualDensity: VisualDensity.compact,
                      onPressed: onRemove,
                    ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ParcelCard(parcel: parcel, onChanged: onChanged),
            ),
          ],
        ],
      ),
    );
  }
}

/// بيانات طرد واحد: النوع (بلاطات الطرد المحفوظة + بلاطة «أخرى»
/// التي تفتح قائمة الأنواع المتبقية)، الوصف، عدد العناصر،
/// قابل للكسر / مواد كيميائية.
class ParcelCard extends StatefulWidget {
  const ParcelCard({super.key, required this.parcel, required this.onChanged});

  final Parcel parcel;
  final ValueChanged<Parcel> onChanged;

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

  /// Opens the list of the types not already shown as tiles in
  /// this parcel; picking one selects it, and the wizard adds
  /// its tile beside this parcel's tiles (before «أخرى»).
  Future<void> _openRemainingTypes() async {
    final picked = await showModalBottomSheet<ParcelType>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _RemainingTypesSheet(
        types: [
          for (final t in ParcelType.values)
            if (t != ParcelType.other && !_parcel.tileTypes.contains(t)) t,
        ],
        current: _parcel.type,
      ),
    );
    if (picked != null) {
      widget.onChanged(_parcel.copyWith(type: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tiles = [..._parcel.tileTypes, ParcelType.other];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.parcelType, style: theme.textTheme.titleSmall),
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
                      _openRemainingTypes();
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
          label: context.l10n.parcelDescription,
          controller: _description,
          hint: context.l10n.parcelDescHint,
          onChanged: (v) => widget.onChanged(_parcel.copyWith(description: v)),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(context.l10n.itemsCount, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        QuantityStepper(
          value: _parcel.itemCount,
          onChanged: (v) => widget.onChanged(_parcel.copyWith(itemCount: v)),
        ),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.fragile, style: theme.textTheme.bodyLarge),
          value: _parcel.isFragile,
          onChanged: (v) => widget.onChanged(_parcel.copyWith(isFragile: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.chemicals, style: theme.textTheme.bodyLarge),
          value: _parcel.hasChemicals,
          onChanged: (v) => widget.onChanged(_parcel.copyWith(hasChemicals: v)),
        ),
      ],
    );
  }
}

/// قائمة الأنواع المتبقية — تظهر عند الضغط على بلاطة «أخرى»،
/// وفيها فقط الأنواع غير المعروضة بلاطاتٍ في هذا الطرد.
class _RemainingTypesSheet extends StatelessWidget {
  const _RemainingTypesSheet({required this.types, required this.current});

  final List<ParcelType> types;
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
            Text(
              context.l10n.otherParcelTypes,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.82,
              children: [
                for (final type in types)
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
