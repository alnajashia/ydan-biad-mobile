import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/shipment_draft.dart';
import '../pickup_slots.dart';
import '../widgets/pickup_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 3 — الاستلام والموعد: طريقة الاستلام، بيانات الاستلام،
/// الموقع على الخريطة، التاريخ والفترة الزمنية.
///
/// The form changes with the pickup method (spec §3.1):
/// - «عنوان آخر»: address + map.
/// - «عنواني المسجل»: the registered address, read-only.
/// - «سأسلم للفرع»: no address, no map — the parcel goes to
///   the chosen branch.
/// The date picker only offers the branch's available dates
/// (`GET /branches/{id}/available-dates`); holidays and closed
/// working days never appear.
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
    this.availableDates = const [],
    this.datesLoading = false,
    this.datesError,
    this.onRetryDates,
    this.registeredAddress,
    this.senderName,
    this.onIamPickupPerson,
  });

  final ShipmentDraft draft;
  final TextEditingController personController;
  final TextEditingController addressController;
  final TextEditingController noteController;
  final TextEditingController dateController;
  final ValueChanged<ShipmentDraft> onDraftChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickLocation;

  /// Open dates for the chosen branch (already excluding
  /// holidays / closed days server-side).
  final List<AvailableDate> availableDates;
  final bool datesLoading;
  final String? datesError;
  final VoidCallback? onRetryDates;

  /// The customer's registered address, for the saved-address
  /// pickup method.
  final String? registeredAddress;

  /// The sender's own name: «أنا الشخص الموجود» fills the
  /// pickup-person field with it (the shipment creator is often
  /// the person present at pickup).
  final String? senderName;
  final VoidCallback? onIamPickupPerson;

  /// The chosen date's branch day (open/close hours), when loaded.
  AvailableDate? get _selectedDay {
    final date = draft.pickupDate;
    if (date == null) return null;
    final day = DateTime(date.year, date.month, date.day);
    for (final d in availableDates) {
      if (d.asDateTime == day) return d;
    }
    return null;
  }

  String? get _branchHours => branchHoursLabel(_selectedDay);

  /// Slots inside the branch's working hours for the chosen date.
  List<BranchSlot> get _slots => branchSlots(_selectedDay);

  bool get _isDropOff => draft.pickupMethod == PickupMethod.dropOffAtBranch;
  bool get _isSavedAddress => draft.pickupMethod == PickupMethod.savedAddress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionHeader(
          icon: Icons.local_shipping_outlined,
          title: context.l10n.pickupFromSender,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          context.l10n.pickupTransportNote,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.brightness == Brightness.dark
                ? AppColors.secondaryLight
                : AppColors.secondaryDark,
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
        Text(context.l10n.pickupSection, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: context.l10n.pickupPerson,
          controller: personController,
          hint: 'محمد عبدالله عبدالمعين',
          prefixIcon: Icons.person_outline,
          validator: AppValidators.fullName,
          textInputAction: TextInputAction.next,
        ),
        if (senderName != null && senderName!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: onIamPickupPerson,
              icon: const Icon(Icons.person_outline, size: 18),
              label: Text(context.l10n.iAmPickupPerson),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (_isDropOff)
          Text(
            context.l10n.pmBranchDesc,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.primary,
            ),
          )
        else if (_isSavedAddress)
          AppTextField(
            label: context.l10n.registeredAddressLabel,
            controller: addressController,
            readOnly: true,
            prefixIcon: Icons.home_outlined,
          )
        else ...[
          AppTextField(
            label: context.l10n.pickupAddress,
            controller: addressController,
            hint: context.l10n.pickupAddressHint,
            prefixIcon: Icons.location_on_outlined,
            validator: (v) =>
                AppValidators.required(v, field: context.l10n.pickupAddress),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.lg),
          MapPlaceholder(
            onPickLocation: onPickLocation,
            latitude: draft.pickupLatitude,
            areaName: draft.pickupAreaName,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: context.l10n.pickupDate,
          controller: dateController,
          readOnly: true,
          onTap: onPickDate,
          suffixIcon: const Icon(Icons.calendar_month_outlined),
        ),
        if (datesLoading) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.l10n.availableDatesLoading,
            style: theme.textTheme.bodySmall,
          ),
        ] else if (datesError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  datesError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              TextButton(
                onPressed: onRetryDates,
                child: Text(context.l10n.retryAction),
              ),
            ],
          ),
        ] else if (availableDates.isEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.l10n.availableDatesEmpty,
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(context.l10n.pickupSlot, style: theme.textTheme.titleSmall),
        if (_branchHours != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l10n.branchWorkingHours(_branchHours!),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var i = 0; i < _slots.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TimeSlotChip(
                  slot: _slots[i].slot,
                  label: _slots[i].label,
                  selected: draft.pickupSlot == _slots[i].slot,
                  onTap: () => onDraftChanged(
                    draft.copyWith(pickupSlot: _slots[i].slot),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: context.l10n.addOptional,
          controller: noteController,
          hint: context.l10n.parcelDescHint,
        ),
      ],
    );
  }
}
