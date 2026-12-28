import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

/// «طلب تعديل الحساب» — personal data is never changed
/// directly. The form is prefilled with the current profile;
/// submitting POSTs an edit request for admin review, and the
/// latest request's status (pending / approved / rejected with
/// its reason) is shown from `GET …/mine`. Works the same for
/// pending-activation and activated accounts.
class AccountEditRequestScreen extends StatefulWidget {
  const AccountEditRequestScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<AccountEditRequestScreen> createState() =>
      _AccountEditRequestScreenState();
}

class _AccountEditRequestScreenState extends State<AccountEditRequestScreen> {
  late final _name = TextEditingController(text: widget.user.fullName);
  late final _phone = TextEditingController(text: widget.user.phone);
  late final _identityNumber = TextEditingController(
    text: widget.user.identityNumber ?? '',
  );
  Gender? _gender;
  IdentityType? _identityType;
  int? _cityId;
  int? _districtId;
  List<ReferenceCity> _cities = const [];
  AccountEditRequest? _request;
  bool _loading = true;
  bool _loadFailed = false;
  bool _submitting = false;

  // The values the form started from: the submit button stays
  // grey until something actually changes, then turns orange.
  late String _initialSnapshot;

  @override
  void initState() {
    super.initState();
    _gender = widget.user.gender;
    _identityType = widget.user.identityType;
    _cityId = widget.user.cityId;
    _districtId = widget.user.districtId;
    _initialSnapshot = _snapshot();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _identityNumber.dispose();
    super.dispose();
  }

  String _snapshot() => [
    _name.text.trim(),
    _phone.text.trim(),
    _gender?.value ?? '',
    _identityType?.value ?? '',
    _identityNumber.text.trim(),
    '${_cityId ?? ''}',
    '${_districtId ?? ''}',
  ].join('|');

  bool get _changed => _snapshot() != _initialSnapshot;

  bool get _requestPending => _request?.isPending ?? false;

  ReferenceCity? get _city => _cities.where((c) => c.id == _cityId).firstOrNull;

  Future<void> _load() async {
    if (!sl.isRegistered<CustomerApiService>()) {
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
      return;
    }
    final api = sl<CustomerApiService>();
    AccountEditRequest? request;
    var failed = false;
    try {
      request = await api.getMyAccountEditRequest();
    } catch (_) {
      failed = true;
    }
    // City/district prefill: the profile first, then the saved
    // «المنزل» address (same place, same ids).
    if (_cityId == null) {
      try {
        final profile = await api.getProfile();
        _cityId = profile.cityId;
        _districtId ??= profile.districtId;
      } catch (_) {}
    }
    if (_cityId == null) {
      try {
        final address = await api.getAddress();
        _cityId = address?.cityId;
        _districtId ??= address?.districtId;
      } catch (_) {}
    }
    List<ReferenceCity> cities;
    try {
      cities = await api.getCities(forceRefresh: true);
    } catch (_) {
      cities = await api.getCachedCities();
    }
    if (!mounted) return;
    setState(() {
      _request = request;
      _loadFailed = failed;
      _cities = cities;
      _loading = false;
      // A rejected request prefills what was asked for, so he
      // can correct it instead of retyping everything.
      if (request != null && request.isRejected) {
        if (request.name != null) _name.text = request.name!;
        if (request.phone != null) _phone.text = request.phone!;
        _gender = Gender.fromValue(request.gender) ?? _gender;
        _identityType =
            IdentityType.fromValue(request.identityType) ?? _identityType;
        if (request.identityNumber != null) {
          _identityNumber.text = request.identityNumber!;
        }
        _cityId = request.cityId ?? _cityId;
        _districtId = request.districtId ?? _districtId;
      }
      _initialSnapshot = _snapshot();
    });
  }

  String? _validate() {
    final l10n = context.l10n;
    if (_name.text.trim().isEmpty) return l10n.nameRequired;
    if (AppValidators.normalizeYemeniPhone(_phone.text) == null) {
      return l10n.invalidPhone;
    }
    if (_gender == null) return l10n.genderRequired;
    if (_identityType == null) return l10n.identityTypeRequired;
    if (_identityNumber.text.trim().isEmpty) {
      return l10n.identityNumberRequired;
    }
    if (_cityId == null) return l10n.cityRequired;
    if ((_city?.districts.isNotEmpty ?? false) && _districtId == null) {
      return l10n.districtRequired;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting || _requestPending) return;
    final error = _validate();
    if (error != null) {
      context.showSnackBar(error, isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      final submitted = await sl<CustomerApiService>().submitAccountEditRequest(
        name: _name.text,
        phone: _phone.text,
        gender: _gender!.value,
        identityType: _identityType!.value,
        identityNumber: _identityNumber.text,
        cityId: _cityId!,
        districtId: _districtId,
      );
      if (!mounted) return;
      setState(() {
        _request = submitted ?? const AccountEditRequest(status: 'pending');
        _initialSnapshot = _snapshot();
      });
      context.showSnackBar(context.l10n.accountEditSubmitted);
      // An approval may already have landed; keep the profile
      // (and the pending-activation gate) in sync.
      await context.read<AuthCubit>().refreshProfile();
    } catch (e) {
      if (mounted) {
        context.showSnackBar(mapExceptionToFailure(e).message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final formEnabled = !_loading && !_submitting && !_requestPending;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountEditRequest)),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.accountEditRequestHint,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _StatusCard(request: _request, loadFailed: _loadFailed),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      label: l10n.fullNameLabel,
                      controller: _name,
                      enabled: formEnabled,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: l10n.phoneLabel,
                      controller: _phone,
                      enabled: formEnabled,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _dropdown<Gender>(
                      label: l10n.genderLabel,
                      value: _gender,
                      enabled: formEnabled,
                      items: [
                        DropdownMenuItem(
                          value: Gender.male,
                          child: Text(l10n.genderMale),
                        ),
                        DropdownMenuItem(
                          value: Gender.female,
                          child: Text(l10n.genderFemale),
                        ),
                      ],
                      onChanged: (v) => setState(() => _gender = v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _dropdown<IdentityType>(
                      label: l10n.identityTypeLabel,
                      value: _identityType,
                      enabled: formEnabled,
                      items: [
                        DropdownMenuItem(
                          value: IdentityType.nationalId,
                          child: Text(l10n.identityNationalId),
                        ),
                        DropdownMenuItem(
                          value: IdentityType.passport,
                          child: Text(l10n.identityPassport),
                        ),
                      ],
                      onChanged: (v) => setState(() => _identityType = v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: l10n.identityNumberLabel,
                      controller: _identityNumber,
                      enabled: formEnabled,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _dropdown<int>(
                      label: l10n.cityLabel,
                      value: _city?.id,
                      enabled: formEnabled,
                      hint: l10n.choosePlaceholder,
                      items: _cities
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.displayName),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() {
                        _cityId = v;
                        _districtId = null;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _dropdown<int>(
                      label: l10n.districtLabel,
                      value: _city?.districts
                          .where((d) => d.id == _districtId)
                          .firstOrNull
                          ?.id,
                      enabled: formEnabled && _city != null,
                      hint: _city == null
                          ? l10n.chooseCityFirst
                          : l10n.choosePlaceholder,
                      items: (_city?.districts ?? const [])
                          .map(
                            (d) => DropdownMenuItem(
                              value: d.id,
                              child: Text(d.displayName),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _districtId = v),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: l10n.accountEditSubmit,
                      isLoading: _submitting,
                      onPressed:
                          (formEnabled &&
                              (_changed || (_request?.isRejected ?? false)))
                          ? _submit
                          : null,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required bool enabled,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<T>(
          initialValue: value,
          hint: hint == null ? null : Text(hint),
          items: items,
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.request, required this.loadFailed});

  final AccountEditRequest? request;
  final bool loadFailed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (icon, text, color) = switch (request) {
      AccountEditRequest(isPending: true) => (
        Icons.hourglass_top_outlined,
        l10n.accountEditRequestPending,
        AppColors.warning,
      ),
      AccountEditRequest(isApproved: true) => (
        Icons.check_circle_outline,
        l10n.accountEditRequestApproved,
        AppColors.success,
      ),
      AccountEditRequest(isRejected: true) => (
        Icons.cancel_outlined,
        l10n.accountEditRequestRejected,
        AppColors.error,
      ),
      _ when loadFailed => (
        Icons.error_outline,
        l10n.accountEditLoadFailed,
        AppColors.error,
      ),
      _ => (
        Icons.info_outline,
        l10n.accountEditNoRequest,
        context.colors.onSurfaceVariant,
      ),
    };
    final reason = request?.rejectionReason;
    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: context.textTheme.titleSmall),
                  if (request?.isRejected == true &&
                      reason != null &&
                      reason.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${l10n.accountEditRejectionReason}: $reason',
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
