import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../shipment_lifecycle/presentation/screens/map_picker_screen.dart';
import '../../../shipment_lifecycle/presentation/widgets/pickup_widgets.dart';
import '../../../../core/widgets/app_back_button.dart';

/// «العنوان» — the customer has ONE saved address, wired to
/// `/api/customer/addresses`. View + edit only: no list, no
/// add-another, no delete. When none is saved yet, the first one
/// can be added; saving always upserts that same address on the
/// backend. The street line is free text; the city/district are
/// picked from the reference catalog and sent as ids, and their
/// names are resolved from the same catalog when displayed.
class SavedAddressesScreen extends StatefulWidget {
  const SavedAddressesScreen({super.key});

  @override
  State<SavedAddressesScreen> createState() => _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends State<SavedAddressesScreen> {
  SavedAddress? _address;
  List<ReferenceCity> _cities = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading || !sl.isRegistered<CustomerApiService>()) return;
    setState(() => _loading = true);
    try {
      final api = sl<CustomerApiService>();
      var address = await api.getAddress();
      // The address typed at registration lives on the profile
      // (customers.current_address + city/district ids), not in
      // customer_addresses — so this screen used to look empty and
      // ask the user to add what he already entered. Sync it once
      // as the one saved address when none exists yet.
      if (address == null) {
        try {
          final profile = await api.getProfile();
          if (profile.cityId != null &&
              profile.currentAddress != null &&
              profile.currentAddress!.trim().isNotEmpty) {
            address = await api.saveAddress(
              label: 'المنزل',
              cityId: profile.cityId!,
              districtId: profile.districtId,
              addressLine: profile.currentAddress!.trim(),
            );
          }
        } catch (_) {
          // Sync is best-effort; the empty state still offers add.
        }
      }
      List<ReferenceCity> cities;
      try {
        cities = await api.getCities(forceRefresh: true);
      } catch (_) {
        cities = await api.getCachedCities();
      }
      if (mounted) {
        setState(() {
          _address = address;
          _cities = cities;
        });
      }
    } catch (_) {
      // Show empty state if unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Add the first address, or edit the existing one — the same
  /// form, prefilled when editing; the backend upserts.
  Future<void> _editAddress() async {
    final existing = _address;
    // The address name is fixed: always «المنزل», never editable.
    final labelCtrl = TextEditingController(text: 'المنزل');
    final lineCtrl = TextEditingController(text: existing?.addressLine ?? '');
    final formKey = GlobalKey<FormState>();
    ReferenceCity? sheetCity = _cities
        .where((c) => c.id == existing?.cityId)
        .firstOrNull;
    ReferenceDistrict? sheetDistrict = sheetCity?.districts
        .where((d) => d.id == existing?.districtId)
        .firstOrNull;
    var saving = false;
    // The home map point: prefilled from the saved address,
    // picked/changed on the same map «عنوان آخر» uses, so the
    // courier gets a pin for saved-address pickup too.
    double? sheetLatitude = existing?.latitude;
    double? sheetLongitude = existing?.longitude;
    String? sheetAreaName;
    var pickingLocation = false;
    // Ahmed's rule: grey disabled until the form is filled
    // (first address) or actually changed (editing), then orange.
    bool canSave() {
      final filled = sheetCity != null && lineCtrl.text.trim().isNotEmpty;
      if (!filled) return false;
      if (existing == null) return true;
      return sheetCity!.id != existing.cityId ||
          sheetDistrict?.id != existing.districtId ||
          lineCtrl.text.trim() != existing.addressLine.trim() ||
          sheetLatitude != existing.latitude ||
          sheetLongitude != existing.longitude;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xxl,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null
                      ? ctx.l10n.addAddressTitle
                      : ctx.l10n.editAddressTitle,
                  style: ctx.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'اسم العنوان',
                  controller: labelCtrl,
                  enabled: false,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<int>(
                  elevation: 0,
                  decoration: InputDecoration(labelText: ctx.l10n.cityLabel),
                  initialValue: sheetCity?.id,
                  hint: Text(ctx.l10n.choosePlaceholder),
                  items: _cities
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.displayName),
                        ),
                      )
                      .toList(),
                  validator: (v) => v == null ? ctx.l10n.cityRequired : null,
                  onChanged: saving
                      ? null
                      : (v) => setSheetState(() {
                          sheetCity = _cities
                              .where((c) => c.id == v)
                              .firstOrNull;
                          sheetDistrict = null;
                        }),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<int>(
                  elevation: 0,
                  decoration: InputDecoration(
                    labelText: ctx.l10n.districtLabel,
                  ),
                  initialValue: sheetDistrict?.id,
                  hint: Text(
                    sheetCity == null
                        ? ctx.l10n.chooseCityFirst
                        : ctx.l10n.choosePlaceholder,
                  ),
                  items: sheetCity == null
                      ? []
                      : sheetCity!.districts
                            .map(
                              (d) => DropdownMenuItem(
                                value: d.id,
                                child: Text(d.displayName),
                              ),
                            )
                            .toList(),
                  onChanged: saving
                      ? null
                      : (v) => setSheetState(() {
                          sheetDistrict = sheetCity?.districts
                              .where((d) => d.id == v)
                              .firstOrNull;
                        }),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: ctx.l10n.addressLineLabel,
                  controller: lineCtrl,
                  onChanged: (_) => setSheetState(() {}),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? ctx.l10n.addressLineRequired
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                MapPlaceholder(
                  latitude: sheetLatitude,
                  areaName: sheetAreaName,
                  onPickLocation: () async {
                    if (pickingLocation || saving) return;
                    pickingLocation = true;
                    try {
                      final picked = await Navigator.of(ctx)
                          .push<MapPickResult>(
                            MaterialPageRoute(
                              builder: (_) => MapPickerScreen(
                                initialLatitude: sheetLatitude,
                                initialLongitude: sheetLongitude,
                                initialAreaName: sheetAreaName,
                              ),
                            ),
                          );
                      if (picked != null && ctx.mounted) {
                        setSheetState(() {
                          sheetLatitude = picked.point.latitude;
                          sheetLongitude = picked.point.longitude;
                          sheetAreaName = picked.areaName;
                        });
                      }
                    } finally {
                      pickingLocation = false;
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'حفظ العنوان',
                  isLoading: saving,
                  onPressed: (saving || !canSave())
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          // Disable + spinner from the first press;
                          // a second tap can never double-submit.
                          setSheetState(() => saving = true);
                          try {
                            await sl<CustomerApiService>().saveAddress(
                              label: 'المنزل',
                              cityId: sheetCity!.id,
                              districtId: sheetDistrict?.id,
                              addressLine: lineCtrl.text,
                              latitude: sheetLatitude,
                              longitude: sheetLongitude,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            // Re-enable on error so he can retry.
                            if (ctx.mounted) {
                              setSheetState(() => saving = false);
                              ctx.showSnackBar(
                                mapExceptionToFailure(e).message,
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final address = _address;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.savedAddresses),
      ),
      body: SafeArea(
        child: _loading && address == null
            ? const Center(child: CircularProgressIndicator())
            : address == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.location_off_outlined,
                        size: 56,
                        color: context.colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        context.l10n.savedAddressesEmpty,
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: context.l10n.addAddressTitle,
                        icon: Icons.add_location_alt_outlined,
                        onPressed: _editAddress,
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: [
                    Card(
                      child: ListTile(
                        contentPadding: AppSpacing.cardPadding,
                        leading: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint(theme.brightness),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(
                          'المنزل',
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          [
                            if (_place(address).isNotEmpty) _place(address),
                            address.addressLine,
                            address.latitude != null
                                ? 'تم تحديد الموقع على الخريطة'
                                : 'لم يُحدد الموقع على الخريطة بعد',
                          ].join('\n'),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: context.l10n.editAction,
                      icon: Icons.edit_outlined,
                      onPressed: _editAddress,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  String _place(SavedAddress a) => [
    a.cityName(_cities),
    a.districtName(_cities),
  ].whereType<String>().join(' - ');
}
