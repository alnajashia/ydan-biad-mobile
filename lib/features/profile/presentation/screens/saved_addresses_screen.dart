import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Saved addresses — wired to `/api/customer/addresses` (list, add,
/// delete). The street line is free text; the city/district are
/// picked from the reference catalog and sent as ids, and their
/// names are resolved from the same catalog when displayed.
class SavedAddressesScreen extends StatefulWidget {
  const SavedAddressesScreen({super.key});

  @override
  State<SavedAddressesScreen> createState() => _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends State<SavedAddressesScreen> {
  List<SavedAddress> _addresses = const [];
  List<ReferenceCity> _cities = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!sl.isRegistered<CustomerApiService>()) return;
    setState(() => _loading = true);
    try {
      final api = sl<CustomerApiService>();
      var list = await api.getAddresses();
      // The address typed at registration lives on the profile
      // (customers.current_address + city/district ids), not in
      // customer_addresses — so this screen used to look empty and
      // ask the user to add what he already entered. Sync it once
      // into saved addresses when the list is empty.
      if (list.isEmpty) {
        try {
          final profile = await api.getProfile();
          if (profile.cityId != null &&
              profile.currentAddress != null &&
              profile.currentAddress!.trim().isNotEmpty) {
            await api.createAddress(
              label: 'المنزل',
              cityId: profile.cityId!,
              districtId: profile.districtId,
              addressLine: profile.currentAddress!.trim(),
              isDefault: true,
            );
            list = await api.getAddresses();
          }
        } catch (_) {
          // Sync is best-effort; the empty state still offers add.
        }
      }
      List<ReferenceCity> cities;
      try {
        cities = await api.getCities();
      } catch (_) {
        cities = await api.getCachedCities();
      }
      if (mounted) {
        setState(() {
          _addresses = list;
          _cities = cities;
        });
      }
    } catch (_) {
      // Show empty state if unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addAddress() async {
    final labelCtrl = TextEditingController(text: 'المنزل');
    final lineCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    ReferenceCity? sheetCity;
    ReferenceDistrict? sheetDistrict;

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
                Text('إضافة عنوان جديد', style: ctx.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'التسمية (المنزل / العمل)',
                  controller: labelCtrl,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<int>(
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
                  onChanged: (v) => setSheetState(() {
                    sheetCity = _cities.where((c) => c.id == v).firstOrNull;
                    sheetDistrict = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<int>(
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
                  onChanged: (v) => setSheetState(() {
                    sheetDistrict = sheetCity?.districts
                        .where((d) => d.id == v)
                        .firstOrNull;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: ctx.l10n.addressLineLabel,
                  controller: lineCtrl,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? ctx.l10n.addressLineRequired
                      : null,
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'حفظ العنوان',
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    await sl<CustomerApiService>().createAddress(
                      label: labelCtrl.text,
                      cityId: sheetCity!.id,
                      districtId: sheetDistrict?.id,
                      addressLine: lineCtrl.text,
                      isDefault: _addresses.isEmpty,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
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

  Future<void> _delete(int id) async {
    await sl<CustomerApiService>().deleteAddress(id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.savedAddresses)),
      floatingActionButton: FloatingActionButton(
        onPressed: _addAddress,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: _loading && _addresses.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _addresses.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  itemCount: _addresses.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, i) {
                    final a = _addresses[i];
                    final place = [
                      a.cityName(_cities),
                      a.districtName(_cities),
                    ].whereType<String>().join(' - ');
                    return Card(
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
                          a.label,
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          place.isEmpty
                              ? a.addressLine
                              : '$place\n${a.addressLine}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.error,
                          ),
                          onPressed: () => _delete(a.id),
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
