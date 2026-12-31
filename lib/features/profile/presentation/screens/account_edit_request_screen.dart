import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/biometric_login_service.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_date_picker.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../auth/presentation/widgets/gender_selector.dart';

/// «طلب تعديل الحساب» — personal data is never changed
/// directly. The form is prefilled with the current profile;
/// submitting POSTs an edit request for admin review, and the
/// latest request still gates resubmission while pending, but
/// no status card is shown (Ahmed, 2026-12-30) and city /
/// district are not fields here — they belong to the address
/// popup; current values ride along silently. Works the same for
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
  late final _identityExpiryDate = TextEditingController(
    text: _dateOnly(widget.user.identityExpiryDate),
  );
  Gender? _gender;
  IdentityType? _identityType;
  int? _cityId;
  int? _districtId;
  AccountEditRequest? _request;
  bool _loading = true;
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
    _identityExpiryDate.dispose();
    super.dispose();
  }

  String _snapshot() => [
    _name.text.trim(),
    _phone.text.trim(),
    _gender?.value ?? '',
    _identityType?.value ?? '',
    _identityNumber.text.trim(),
    _identityExpiryDate.text.trim(),
  ].join('|');

  bool get _changed => _snapshot() != _initialSnapshot;

  bool get _requestPending => _request?.isPending ?? false;

  Future<void> _load() async {
    if (!sl.isRegistered<CustomerApiService>()) {
      setState(() => _loading = false);
      return;
    }
    final api = sl<CustomerApiService>();
    AccountEditRequest? request;
    try {
      request = await api.getMyAccountEditRequest();
    } catch (_) {
      // No status card (Ahmed, 2026-12-30): a failed status
      // load never blocks or banners the form.
    }
    // City/district prefill: the profile first, then the saved
    // saved address (same place, same ids).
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
    if (!mounted) return;
    setState(() {
      _request = request;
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
        if (request.identityExpiryDate != null) {
          _identityExpiryDate.text = _dateOnly(request.identityExpiryDate);
        }
      }
      _initialSnapshot = _snapshot();
    });
  }

  String? _validate() {
    final l10n = context.l10n;
    if (_name.text.trim().isEmpty) return l10n.nameRequired;
    final phoneError = AppValidators.yemeniPhone(_phone.text);
    if (phoneError != null) return phoneError;
    if (_gender == null) return l10n.genderRequired;
    if (_identityType == null) return l10n.identityTypeRequired;
    if (_identityNumber.text.trim().isEmpty) {
      return l10n.identityNumberRequired;
    }
    if (DateTime.tryParse(_identityExpiryDate.text.trim()) == null) {
      return l10n.identityExpiryRequired;
    }
    return null;
  }

  static String _dateOnly(String? value) {
    final text = value?.trim() ?? '';
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return text;
    return '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-'
        '${parsed.day.toString().padLeft(2, '0')}';
  }

  bool _pickingDate = false;

  Future<void> _pickIdentityExpiryDate() async {
    if (_pickingDate) return;
    _pickingDate = true;
    try {
      final current = DateTime.tryParse(_identityExpiryDate.text.trim());
      final picked = await showAppDatePicker(
        context: context,
        initialDate: current ?? DateTime.now().add(const Duration(days: 365)),
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        helpText: context.l10n.identityExpiryLabel,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _identityExpiryDate.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-'
            '${picked.day.toString().padLeft(2, '0')}';
      });
    } finally {
      _pickingDate = false;
    }
  }

  Future<void> _submit() async {
    if (_submitting || _requestPending) return;
    final error = _validate();
    if (error != null) {
      context.showSnackBar(error, isError: true);
      return;
    }
    if (sl.isRegistered<BiometricLoginService>()) {
      final ok = await sl<BiometricLoginService>().confirmOperation(
        context.l10n.biometricConfirmReason,
      );
      if (!mounted) return;
      if (!ok) {
        context.showSnackBar(context.l10n.biometricFailed, isError: true);
        return;
      }
    }
    setState(() => _submitting = true);
    try {
      final submitted = await sl<CustomerApiService>().submitAccountEditRequest(
        name: _name.text,
        phone: _phone.text,
        gender: _gender!.value,
        identityType: _identityType!.value,
        identityNumber: _identityNumber.text,
        identityExpiryDate: _identityExpiryDate.text,
        cityId: _cityId,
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
      appBar: AppHeader(title: l10n.accountEditRequest),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                    Text(
                      l10n.genderLabel,
                      style: context.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GenderSelector(
                      value: _gender,
                      enabled: formEnabled,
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
                    AppTextField(
                      label: l10n.identityExpiryLabel,
                      controller: _identityExpiryDate,
                      enabled: formEnabled,
                      readOnly: true,
                      onTap: formEnabled ? _pickIdentityExpiryDate : null,
                      suffixIcon: const Icon(
                        Icons.calendar_month_outlined,
                        color: AppColors.primary,
                      ),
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
          elevation: 0,
          initialValue: value,
          hint: hint == null ? null : Text(hint),
          items: items,
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}
