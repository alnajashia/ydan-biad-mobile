import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../shipment_lifecycle/presentation/screens/map_picker_screen.dart';
import '../../../shipment_lifecycle/presentation/widgets/pickup_widgets.dart';

/// «تعديل العنوان» popup (Ahmed, 2026-12-29): there is NO
/// separate address screen. The address shows inside personal
/// info, and its edit button opens this popup with the current
/// address fields prefilled; «تعديل» saves directly. No address
/// name field and no «المنزل» label anywhere.
Future<bool> showEditAddressPopup(BuildContext context) async {
  if (!sl.isRegistered<CustomerApiService>()) return false;
  final api = sl<CustomerApiService>();

  // The popup opens IMMEDIATELY with a loading indicator
  // (Ahmed, 2026-12-30): address + cities load behind it,
  // never a silent wait after pressing «تعديل العنوان».
  SavedAddress? existing;
  var cities = <ReferenceCity>[];
  var loading = true;
  var loadStarted = false;
  final lineCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  ReferenceCity? city;
  ReferenceDistrict? district;
  var saving = false;
  double? latitude;
  double? longitude;
  String? areaName;
  var pickingLocation = false;

  Future<void> load(StateSetter setState) async {
    try {
      existing = await api.getAddress();
      if (existing == null) {
        // The address typed at registration lives on the profile,
        // not in customer_addresses — sync it once as the one
        // saved address so the popup opens prefilled with it.
        try {
          final profile = await api.getProfile();
          if (profile.cityId != null &&
              profile.currentAddress != null &&
              profile.currentAddress!.trim().isNotEmpty) {
            existing = await api.saveAddress(
              label: 'العنوان',
              cityId: profile.cityId!,
              districtId: profile.districtId,
              addressLine: profile.currentAddress!.trim(),
            );
          }
        } catch (_) {}
      }
      try {
        cities = await api.getCities(forceRefresh: true);
      } catch (_) {
        cities = await api.getCachedCities();
      }
    } catch (_) {}
    lineCtrl.text = existing?.addressLine ?? '';
    city = cities.where((c) => c.id == existing?.cityId).firstOrNull;
    district = city?.districts
        .where((d) => d.id == existing?.districtId)
        .firstOrNull;
    latitude = existing?.latitude;
    longitude = existing?.longitude;
    loading = false;
    if (context.mounted) setState(() {});
  }

  // Grey disabled until filled (first address) or actually
  // changed (editing), then orange.
  bool canSave() {
    if (loading || city == null || lineCtrl.text.trim().isEmpty) {
      return false;
    }
    if (existing == null) return true;
    return city!.id != existing!.cityId ||
        district?.id != existing!.districtId ||
        lineCtrl.text.trim() != existing!.addressLine.trim() ||
        latitude != existing!.latitude ||
        longitude != existing!.longitude;
  }

  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: !saving,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        if (!loadStarted) {
          loadStarted = true;
          load(setState);
        }
        return AlertDialog(
          title: Text(
            (!loading && existing == null)
                ? ctx.l10n.addAddressTitle
                : ctx.l10n.editAddressTitle,
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: loading
                ? const SizedBox(
                    height: 180,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<int>(
                            elevation: 0,
                            decoration: InputDecoration(
                              labelText: ctx.l10n.cityLabel,
                            ),
                            initialValue: city?.id,
                            hint: Text(ctx.l10n.choosePlaceholder),
                            items: cities
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(c.displayName),
                                  ),
                                )
                                .toList(),
                            validator: (v) =>
                                v == null ? ctx.l10n.cityRequired : null,
                            onChanged: saving
                                ? null
                                : (v) => setState(() {
                                    city = cities
                                        .where((c) => c.id == v)
                                        .firstOrNull;
                                    district = null;
                                  }),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          DropdownButtonFormField<int>(
                            elevation: 0,
                            decoration: InputDecoration(
                              labelText: ctx.l10n.districtLabel,
                            ),
                            initialValue: district?.id,
                            hint: Text(
                              city == null
                                  ? ctx.l10n.chooseCityFirst
                                  : ctx.l10n.choosePlaceholder,
                            ),
                            items: city == null
                                ? []
                                : city!.districts
                                      .map(
                                        (d) => DropdownMenuItem(
                                          value: d.id,
                                          child: Text(d.displayName),
                                        ),
                                      )
                                      .toList(),
                            onChanged: saving
                                ? null
                                : (v) => setState(() {
                                    district = city?.districts
                                        .where((d) => d.id == v)
                                        .firstOrNull;
                                  }),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            label: ctx.l10n.addressLineLabel,
                            controller: lineCtrl,
                            onChanged: (_) => setState(() {}),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? ctx.l10n.addressLineRequired
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          MapPlaceholder(
                            latitude: latitude,
                            areaName: areaName,
                            onPickLocation: () async {
                              if (pickingLocation || saving) return;
                              pickingLocation = true;
                              try {
                                final picked = await Navigator.of(ctx)
                                    .push<MapPickResult>(
                                      MaterialPageRoute(
                                        builder: (_) => MapPickerScreen(
                                          initialLatitude: latitude,
                                          initialLongitude: longitude,
                                          initialAreaName: areaName,
                                        ),
                                      ),
                                    );
                                if (picked != null && ctx.mounted) {
                                  setState(() {
                                    latitude = picked.point.latitude;
                                    longitude = picked.point.longitude;
                                    areaName = picked.areaName;
                                  });
                                }
                              } finally {
                                pickingLocation = false;
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: Text(ctx.l10n.cancel),
            ),
            SizedBox(
              width: 140,
              child: AppButton(
                label: ctx.l10n.editAction,
                isLoading: saving,
                onPressed: (saving || !canSave())
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        setState(() => saving = true);
                        try {
                          await api.saveAddress(
                            label: 'العنوان',
                            cityId: city!.id,
                            districtId: district?.id,
                            addressLine: lineCtrl.text,
                            latitude: latitude,
                            longitude: longitude,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop(true);
                        } catch (e) {
                          if (ctx.mounted) {
                            setState(() => saving = false);
                            ctx.showSnackBar(mapExceptionToFailure(e).message);
                          }
                        }
                      },
              ),
            ),
          ],
        );
      },
    ),
  );
  // Not disposed here: the dialog exit animation still builds
  // with it after the future completes.
  return saved == true;
}
