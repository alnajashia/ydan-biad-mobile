import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../widgets/orange_circles_background.dart';
import '../widgets/profile_avatar.dart';
import 'account_edit_request_screen.dart';
import '../widgets/edit_address_popup.dart';
import '../../../../core/widgets/app_header.dart';

/// «المعلومات الشخصية» — avatar ring, name and phone on top,
/// then one clean card of label–value rows (real fields only:
/// name, phone, gender, city, district, identity type/number,
/// account status) with the edit-request action at the card's
/// bottom. Read-only: changes go through the account-edit
/// request, never a direct edit.
class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  String? _cityName;
  String? _districtName;
  String? _addressText;
  bool _openingAddress = false;

  /// The saved address decided the city/district rows; the
  /// login-time user snapshot must not overwrite them after.
  bool _placeFromAddress = false;

  @override
  void initState() {
    super.initState();
    _resolvePlace();
    _loadAddress();
  }

  Future<void> _resolvePlace() async {
    final user = widget.user;
    if (user.cityId == null || !sl.isRegistered<CustomerApiService>()) return;
    try {
      final cities = await sl<CustomerApiService>().getCities();
      for (final city in cities) {
        if (city.id != user.cityId) continue;
        String? district;
        for (final d in city.districts) {
          if (d.id == user.districtId) district = d.displayName;
        }
        if (mounted && !_placeFromAddress) {
          setState(() {
            _cityName = city.displayName;
            _districtName = district;
          });
        }
        return;
      }
    } catch (_) {
      // Names stay unresolved; the rows are simply omitted.
    }
  }

  Future<void> _loadAddress() async {
    if (!sl.isRegistered<CustomerApiService>()) return;
    try {
      final api = sl<CustomerApiService>();
      final address = await api.getAddress();
      if (address == null) return;
      var text = address.addressLine;
      String? cityName;
      String? districtName;
      try {
        final cities = await api.getCities();
        text = address.fullAddress(cities);
        // City/district rows follow the one saved address, not
        // the login-time snapshot: editing «العنوان» to another
        // city/district updates these rows in the same load.
        cityName = address.cityName(cities);
        districtName = address.districtName(cities);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _addressText = text;
          if (cityName != null || districtName != null) {
            _placeFromAddress = true;
            _cityName = cityName;
            _districtName = districtName;
          }
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = widget.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final verifiedDate = user.accountVerifiedAt?.split('T').first;
    final rows = <(String, String)>[
      (l10n.fullNameLabel, user.fullName),
      (l10n.phoneLabel, user.phone),
      if (user.gender != null)
        (
          l10n.genderLabel,
          user.gender == Gender.male ? l10n.genderMale : l10n.genderFemale,
        ),
      if (_cityName != null) (l10n.cityLabel, _cityName!),
      if (_districtName != null) (l10n.districtLabel, _districtName!),
      if (user.identityType != null)
        (
          l10n.identityTypeLabel,
          user.identityType == IdentityType.nationalId
              ? l10n.identityNationalId
              : l10n.identityPassport,
        ),
      if (user.identityNumber != null)
        (l10n.identityNumberLabel, user.identityNumber!),
      if (user.identityExpiryDate != null)
        (l10n.identityExpiryLabel, user.identityExpiryDate!),
      (l10n.addressTitle, _addressText ?? '—'),
    ];
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.primaryLight.withValues(alpha: 0.55),
      appBar: AppHeader(
        title: l10n.personalInfo,
        backgroundColor: Colors.transparent,
      ),
      body: OrangeCirclesBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                Center(child: ProfileAvatar(user: user, radius: 48)),
                const SizedBox(height: AppSpacing.md),
                Text(
                  user.fullName,
                  textAlign: TextAlign.center,
                  style: context.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  user.phone,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                if (verifiedDate != null && verifiedDate.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '${l10n.verifiedSince} $verifiedDate',
                    textAlign: TextAlign.center,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xxl),
                Text(l10n.personalInfo, style: context.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.surfaceDark
                        : context.colors.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: isDark
                          ? AppColors.surfaceMutedDark
                          : context.theme.dividerColor,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            // Address reads city - district - street
                            // from the start side (right in Arabic):
                            // stacked full-width so it never renders
                            // as an LTR line at the far end.
                            child: rows[i].$1 == l10n.addressTitle
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rows[i].$1,
                                        style: context.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: context
                                                  .colors
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        rows[i].$2,
                                        textDirection: Directionality.of(
                                          context,
                                        ),
                                        textAlign: TextAlign.start,
                                        style: context.textTheme.titleSmall,
                                      ),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      SizedBox(
                                        width: 140,
                                        child: Text(
                                          rows[i].$1,
                                          style: context.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: context
                                                    .colors
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Text(
                                          rows[i].$2,
                                          textAlign: TextAlign.start,
                                          style: context.textTheme.titleSmall,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                        const Divider(height: 1),
                        const SizedBox(height: AppSpacing.lg),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  AccountEditRequestScreen(user: user),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          label: Text(l10n.accountEditRequest),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.borderPill,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          // Immediate feedback (Ahmed, 2026-12-30):
                          // spinner + disabled the moment it is
                          // pressed, never a dead-looking button
                          // while the popup loads.
                          onPressed: _openingAddress
                              ? null
                              : () async {
                                  setState(() => _openingAddress = true);
                                  try {
                                    final saved = await showEditAddressPopup(
                                      context,
                                    );
                                    if (saved && mounted) _loadAddress();
                                  } finally {
                                    if (mounted) {
                                      setState(() => _openingAddress = false);
                                    }
                                  }
                                },
                          icon: _openingAddress
                              ? const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.location_on_outlined,
                                  size: 19,
                                ),
                          label: Text(l10n.editAddressTitle),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.borderPill,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
