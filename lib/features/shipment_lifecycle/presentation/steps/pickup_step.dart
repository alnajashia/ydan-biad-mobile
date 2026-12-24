import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/pickup_person_id_hint.dart';
import '../../domain/entities/shipment_draft.dart';
import '../widgets/pickup_widgets.dart';
import '../widgets/wizard_chrome.dart';

/// الخطوة 3 — الاستلام والموعد: طريقة الاستلام وبياناتها.
///
/// The form changes with the pickup method (Ahmed, 2026-12-16):
/// - «سأسلم الطرد للفرع»: ALL fields, the hint and the date are
///   hidden — no courier is coming, so nothing to schedule; the
///   sender may drop the shipment at any branch.
/// - «استخدام عنواني المسجل»: a hint that the courier will come
///   to the registered address, shown read-only.
/// - «عنوان آخر»: city + district dropdowns (required — they
///   decide which branches see the shipment), address details
///   and the map point for the courier. The map may suggest the
///   city/district; the dropdown choice is authoritative.
/// Under the pickup-person field a fixed notice says the
/// person present at pickup must have the same name as on
/// their ID card (Ahmed, 2026-12-23, item 4); it shows for
/// both home-pickup methods and is hidden with the rest of
/// the form on branch dropoff, where no pickup person is
/// asked for.
/// The pickup date is home-pickup only, and there is no time
/// slot — the system has one period only. The date picker only
/// offers available dates (`GET /branches/{id}/available-dates`);
/// holidays and closed working days never appear.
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
    this.cities = const [],
    this.citiesLoading = false,
    this.citiesError,
    this.onRetryCities,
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

  /// Live city/district catalog for the another-address dropdowns.
  final List<ReferenceCity> cities;
  final bool citiesLoading;
  final String? citiesError;
  final VoidCallback? onRetryCities;

  /// The customer's registered address, for the saved-address
  /// pickup method.
  final String? registeredAddress;

  /// The sender's own name: «أنا الشخص الموجود» fills the
  /// pickup-person field with it (the shipment creator is often
  /// the person present at pickup).
  final String? senderName;
  final VoidCallback? onIamPickupPerson;

  bool get _isDropOff => draft.pickupMethod == PickupMethod.dropOffAtBranch;
  bool get _isSavedAddress => draft.pickupMethod == PickupMethod.savedAddress;

  ReferenceCity? get _selectedCity {
    for (final city in cities) {
      if (city.id == draft.pickupCityId) return city;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.brightness == Brightness.dark
          ? AppColors.secondaryLight
          : AppColors.secondaryDark,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WizardSectionHeader(
          icon: Icons.local_shipping_outlined,
          title: context.l10n.pickupFromSender,
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final method in PickupMethod.values)
          PickupMethodOption(
            method: method,
            selected: draft.pickupMethod == method,
            onTap: () => onDraftChanged(draft.copyWith(pickupMethod: method)),
          ),
        // Branch dropoff hides everything below: no hint, no
        // fields, no date, no note.
        if (!_isDropOff) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _isSavedAddress
                ? context.l10n.pickupRegisteredHint
                : context.l10n.pickupTransportNote,
            style: hintStyle,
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
          const SizedBox(height: AppSpacing.sm),
          const PickupPersonIdHint(),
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
          if (_isSavedAddress) ...[
            AppTextField(
              label: context.l10n.registeredAddressLabel,
              controller: addressController,
              readOnly: true,
              prefixIcon: Icons.home_outlined,
            ),
            const SizedBox(height: AppSpacing.lg),
            // The courier needs a pin for the registered address
            // too — prefilled from the saved address when it has
            // one, adjustable here for this shipment.
            MapPlaceholder(
              onPickLocation: onPickLocation,
              latitude: draft.pickupLatitude,
              areaName: draft.pickupAreaName,
            ),
          ]
          else ...[
            if (citiesLoading)
              const Center(child: CircularProgressIndicator())
            else if (citiesError != null && cities.isEmpty)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      citiesError!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onRetryCities,
                    child: Text(context.l10n.retryAction),
                  ),
                ],
              )
            else ...[
              DropdownButtonFormField<int>(
                // Keyed by the selected id so a map suggestion
                // pre-filling the draft rebuilds the field.
                key: ValueKey('pickup-city-${draft.pickupCityId}'),
                decoration: InputDecoration(
                  labelText: context.l10n.cityLabel,
                  prefixIcon: const Icon(Icons.location_city_outlined),
                ),
                initialValue: _selectedCity?.id,
                hint: Text(context.l10n.choosePlaceholder),
                items: cities
                    .map(
                      (c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.nameAr)),
                    )
                    .toList(),
                validator: (v) => v == null ? context.l10n.cityRequired : null,
                onChanged: (id) {
                  if (id == null) return;
                  final city = cities.where((c) => c.id == id).firstOrNull;
                  if (city == null) return;
                  onDraftChanged(
                    draft.copyWith(
                      pickupCityId: city.id,
                      pickupCityName: city.nameAr,
                      clearPickupDistrict: true,
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<int>(
                key: ValueKey(
                  'pickup-district-${draft.pickupCityId}-${draft.pickupDistrictId}',
                ),
                decoration: InputDecoration(
                  labelText: context.l10n.districtLabel,
                  prefixIcon: const Icon(Icons.map_outlined),
                ),
                initialValue:
                    _selectedCity?.districts.any(
                          (d) => d.id == draft.pickupDistrictId,
                        ) ==
                        true
                    ? draft.pickupDistrictId
                    : null,
                hint: Text(
                  _selectedCity == null
                      ? context.l10n.chooseCityFirst
                      : context.l10n.choosePlaceholder,
                ),
                items: (_selectedCity?.districts ?? const <ReferenceDistrict>[])
                    .map(
                      (d) =>
                          DropdownMenuItem(value: d.id, child: Text(d.nameAr)),
                    )
                    .toList(),
                validator: (v) =>
                    v == null ? context.l10n.districtRequired : null,
                onChanged: _selectedCity == null
                    ? null
                    : (id) {
                        if (id == null) return;
                        final district = _selectedCity!.districts
                            .where((d) => d.id == id)
                            .firstOrNull;
                        if (district == null) return;
                        onDraftChanged(
                          draft.copyWith(
                            pickupDistrictId: district.id,
                            pickupDistrictName: district.nameAr,
                          ),
                        );
                      },
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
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
          AppTextField(
            label: context.l10n.addOptional,
            controller: noteController,
            hint: context.l10n.parcelDescHint,
          ),
        ],
      ],
    );
  }
}
