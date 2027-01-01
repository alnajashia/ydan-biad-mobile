import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/reference_models.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../domain/entities/parcel.dart';
import '../widgets/shipment_detail_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 2 — تفاصيل الشحنة: الطرود كأقسام قابلة للطي (أكورديون).
/// كل طرد له ترويسة دائمة الظهور (رقمه + نوعه + سهم فتح/إغلاق)،
/// والضغط عليها يُظهر بياناته أو يخفيها — فلا تتراكم البطاقات مفتوحة
/// مهما كثرت الطرود. زر «+» بجانب العنوان يضيف طرداً جديداً
/// ويفتحه مباشرة.
///
/// Parcel types come from the live catalog
/// (`GET /customer/reference/parcel-types`); the «أخرى» sheet
/// lists every catalog type not already tiled, plus a «طلب نوع
/// جديد» action that posts to `POST /customer/parcel-types/request`.
class ShipmentDetailsStep extends StatefulWidget {
  const ShipmentDetailsStep({
    super.key,
    required this.parcels,
    required this.onAddParcel,
    required this.onParcelChanged,
    required this.onRemoveParcel,
    required this.onShowPrices,
    this.catalogTypes = const [],
    this.catalogLoading = false,
    this.catalogError,
    this.onRetryCatalog,
    this.onRequestType,
  });

  final List<Parcel> parcels;
  final VoidCallback onAddParcel;
  final void Function(int index, Parcel parcel) onParcelChanged;
  final ValueChanged<int> onRemoveParcel;
  final VoidCallback onShowPrices;

  /// Live parcel-type catalog (empty while loading / on error —
  /// the built-in enum list, which mirrors the seeded catalog,
  /// is the fallback for the «أخرى» sheet).
  final List<ParcelTypeRef> catalogTypes;
  final bool catalogLoading;
  final String? catalogError;
  final VoidCallback? onRetryCatalog;

  /// Posts a new-type request; returns true when the server
  /// accepted it. Null when the API is unavailable.
  final Future<bool> Function(String name, String? description)? onRequestType;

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
        if (widget.catalogLoading)
          const Center(child: CircularProgressIndicator())
        else if (widget.catalogError != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.catalogError!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onRetryCatalog,
                child: Text(context.l10n.retryAction),
              ),
            ],
          ),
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
            catalogTypes: widget.catalogTypes,
            onRequestType: widget.onRequestType,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        // Price list — option 3 chosen by Ahmed (2026-12-30):
        // a plain tappable row between hairlines, no card.
        Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: theme.dividerColor),
              bottom: BorderSide(color: theme.dividerColor),
            ),
          ),
          child: Material(
            color: AppColors.transparent,
            child: InkWell(
              onTap: widget.onShowPrices,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryTint(theme.brightness),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        context.l10n.pricesTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: theme.colorScheme.onSurfaceVariant,
                      size: 16,
                    ),
                  ],
                ),
              ),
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
    required this.catalogTypes,
    required this.onRequestType,
  });

  final Parcel parcel;
  final int index;
  final bool expanded;
  final bool canRemove;
  final VoidCallback onToggle;
  final ValueChanged<Parcel> onChanged;
  final VoidCallback onRemove;
  final List<ParcelTypeRef> catalogTypes;
  final Future<bool> Function(String name, String? description)? onRequestType;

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
                  Text(parcel.typeLabel, style: theme.textTheme.bodyMedium),
                  if (canRemove)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      tooltip: context.l10n.removeParcel,
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        final confirmed = await showConfirmDeleteDialog(
                          context,
                          title: context.l10n.permanentDeleteConfirmTitle,
                          body: context.l10n.parcelDeleteConfirmBody,
                          confirmLabel: context.l10n.removeParcel,
                        );
                        if (confirmed) onRemove();
                      },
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
              child: ParcelCard(
                parcel: parcel,
                onChanged: onChanged,
                catalogTypes: catalogTypes,
                onRequestType: onRequestType,
              ),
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
  const ParcelCard({
    super.key,
    required this.parcel,
    required this.onChanged,
    this.catalogTypes = const [],
    this.onRequestType,
  });

  final Parcel parcel;
  final ValueChanged<Parcel> onChanged;
  final List<ParcelTypeRef> catalogTypes;
  final Future<bool> Function(String name, String? description)? onRequestType;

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

  /// The catalog types not already shown as tiles in this parcel.
  /// Falls back to the built-in enum list (which mirrors the
  /// seeded catalog) when the live list has not loaded.
  List<ParcelTypeRef> get _remainingTypes {
    final tiledCodes = {
      ..._parcel.tileTypes,
      if (_parcel.typeCode != null) _parcel.typeCode,
    };
    final catalog = widget.catalogTypes.isNotEmpty
        ? widget.catalogTypes
        : [
            for (final t in ParcelType.values)
              if (t != ParcelType.other)
                ParcelTypeRef(code: t.name, nameAr: t.label),
          ];
    return [
      for (final ref in catalog)
        if (ref.code != 'other' && !tiledCodes.contains(ref.code)) ref,
    ];
  }

  /// The effective code of the selected type: a catalog code when
  /// the type came from the live list, otherwise the enum name.
  String get _currentCode => _parcel.typeCode ?? _parcel.type.name;

  /// The live Arabic name of a catalog code, falling back to the
  /// built-in label (or the code itself for an unknown code).
  String _labelForCode(String code) {
    for (final ref in widget.catalogTypes) {
      if (ref.code == code) return ref.nameAr;
    }
    for (final t in ParcelType.values) {
      if (t.name == code) return t.label;
    }
    return code;
  }

  /// Selects the tile with [code]: a built-in type by its enum
  /// value, a catalog type as `other` + its live code and name —
  /// the wizard then turns it into a tile (see
  /// [ParcelType.applyChoiceToTiles]).
  void _selectTypeCode(String code) {
    final enumValue = ParcelType.values
        .where((t) => t.name == code)
        .firstOrNull;
    if (enumValue != null) {
      widget.onChanged(
        _parcel.copyWith(type: enumValue, typeCode: null, typeNameAr: null),
      );
    } else {
      widget.onChanged(
        _parcel.copyWith(
          type: ParcelType.other,
          typeCode: code,
          typeNameAr: _labelForCode(code),
        ),
      );
    }
  }

  /// Opens the list of the remaining types; picking one selects
  /// it, and the wizard adds its tile beside this parcel's tiles
  /// (before «أخرى»). A catalog-only type (no enum value) is kept
  /// as `type_code` + its live name.
  Future<void> _openRemainingTypes() async {
    final picked = await showModalBottomSheet<ParcelTypeRef>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _RemainingTypesSheet(
        types: _remainingTypes,
        currentCode: _parcel.typeCode ?? _parcel.type.name,
        onRequestType: widget.onRequestType,
      ),
    );
    if (picked == null) return;
    final enumValue = ParcelType.values
        .where((t) => t.name == picked.code)
        .firstOrNull;
    if (enumValue != null) {
      widget.onChanged(
        _parcel.copyWith(type: enumValue, typeCode: null, typeNameAr: null),
      );
    } else {
      widget.onChanged(
        _parcel.copyWith(
          type: ParcelType.other,
          typeCode: picked.code,
          typeNameAr: picked.nameAr,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Tiles are catalog codes (a custom type is a tile like any
    // other) plus the trailing «أخرى» tile that opens the rest.
    final tileCodes = [..._parcel.tileTypes, 'other'];
    final currentCode = _currentCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.parcelType, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (var i = 0; i < tileCodes.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final code = tileCodes[i];
                    final enumValue = ParcelType.values
                        .where((t) => t.name == code)
                        .firstOrNull;
                    return ParcelTypeTile(
                      type: enumValue ?? ParcelType.parcel,
                      selected: code == currentCode,
                      labelOverride: enumValue != null
                          ? null
                          : _labelForCode(code),
                      iconOverride: enumValue != null
                          ? null
                          : Icons.category_outlined,
                      onTap: () {
                        if (code == 'other') {
                          _openRemainingTypes();
                        } else {
                          _selectTypeCode(code);
                        }
                      },
                    );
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
/// وفيها فقط الأنواع غير المعروضة بلاطاتٍ في هذا الطرد، مع زر
/// «طلب نوع جديد» الذي يرسل الطلب لمدير النظام.
class _RemainingTypesSheet extends StatefulWidget {
  const _RemainingTypesSheet({
    required this.types,
    required this.currentCode,
    required this.onRequestType,
  });

  final List<ParcelTypeRef> types;
  final String currentCode;
  final Future<bool> Function(String name, String? description)? onRequestType;

  @override
  State<_RemainingTypesSheet> createState() => _RemainingTypesSheetState();
}

class _RemainingTypesSheetState extends State<_RemainingTypesSheet> {
  bool _requesting = false;

  List<ParcelTypeRef> get types => widget.types;
  String get currentCode => widget.currentCode;
  Future<bool> Function(String name, String? description)? get onRequestType =>
      widget.onRequestType;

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
                for (final ref in types)
                  ParcelTypeTile(
                    type:
                        ParcelType.values
                            .where((t) => t.name == ref.code)
                            .firstOrNull ??
                        ParcelType.parcel,
                    selected: ref.code == currentCode,
                    labelOverride:
                        ParcelType.values.any((t) => t.name == ref.code)
                        ? null
                        : ref.nameAr,
                    iconOverride:
                        ParcelType.values.any((t) => t.name == ref.code)
                        ? null
                        : Icons.category_outlined,
                    onTap: () => Navigator.of(context).pop(ref),
                  ),
              ],
            ),
            if (onRequestType != null) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _requesting
                      ? null
                      : () async {
                          setState(() => _requesting = true);
                          try {
                            final requested = await _showRequestDialog(context);
                            if (requested == null || !context.mounted) {
                              return;
                            }
                            final ok = await onRequestType!(
                              requested.$1,
                              requested.$2,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? context.l10n.requestTypeSent
                                      : context.l10n.requestTypeFailed,
                                ),
                              ),
                            );
                            Navigator.of(context).pop();
                          } finally {
                            if (mounted) {
                              setState(() => _requesting = false);
                            }
                          }
                        },
                  icon: _requesting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_circle_outline),
                  label: Text(context.l10n.requestNewType),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<(String, String?)?> _showRequestDialog(BuildContext context) async {
    final name = TextEditingController();
    final description = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<(String, String?)?>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(dialogContext.l10n.requestNewTypeTitle),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  label: dialogContext.l10n.requestTypeNameLabel,
                  controller: name,
                  onChanged: (_) => setDialogState(() {}),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? dialogContext.l10n.requestTypeNameRequired
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: dialogContext.l10n.requestTypeDescLabel,
                  controller: description,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(dialogContext.l10n.back),
            ),
            FilledButton(
              onPressed: name.text.trim().isEmpty
                  ? null
                  : () {
                      if (!(formKey.currentState?.validate() ?? false)) {
                        return;
                      }
                      Navigator.of(dialogContext).pop((
                        name.text.trim(),
                        description.text.trim().isEmpty
                            ? null
                            : description.text.trim(),
                      ));
                    },
              child: Text(dialogContext.l10n.confirm),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    description.dispose();
    return result;
  }
}
