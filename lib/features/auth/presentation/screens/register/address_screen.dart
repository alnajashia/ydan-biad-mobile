import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/services/customer_api_service.dart';
import '../../../../../core/services/reference_models.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_states.dart';
import '../../cubit/auth_cubit.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/build_dropdown.dart';
import '../../widgets/build_input.dart';
import '../../widgets/form_button.dart';
import '../../widgets/retry_countdown.dart';

/// Registration step 4: city (from `GET /customer/reference/cities`),
/// district (from the chosen city's districts — the district must
/// belong to the city, enforced server-side too) and the current
/// residence address. «إنشاء الحساب» submits everything to
/// POST /register with `city_id`/`district_id`/`residence_address`.
class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen>
    with RetryCountdownMixin {
  List<ReferenceCity> _cities = const [];
  ReferenceCity? _city;
  ReferenceDistrict? _district;
  late final _address = TextEditingController(
    text: context.read<RegisterCubit>().state.data.addressLine,
  );

  bool _loading = true;

  /// Account created; signing in automatically to enter the
  /// normal shell in its disabled pending state.
  bool _entering = false;
  String? _loadError;
  String? _cityError;
  String? _districtError;
  String? _addressError;

  @override
  void initState() {
    super.initState();
    // A registration block imposed before leaving this screen
    // resumes its countdown instead of resetting.
    restoreRetryCountdown(
      'register',
      context.read<RegisterCubit>().state.data.phone,
    );
    _loadCities();
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    if (!sl.isRegistered<CustomerApiService>()) {
      setState(() {
        _loading = false;
        _loadError = context.l10n.citiesLoadError;
      });
      return;
    }
    final api = sl<CustomerApiService>();
    try {
      final cities = await api.getCities(forceRefresh: true);
      if (!mounted) return;
      setState(() {
        _cities = cities;
        _loading = false;
      });
      _restoreSelection();
    } catch (_) {
      if (!mounted) return;
      // Offline fallback: the last cached reference list, so the
      // form still opens; the live list refreshes next time.
      final cached = await api.getCachedCities();
      if (!mounted) return;
      setState(() {
        _cities = cached;
        _loading = false;
        if (cached.isEmpty) _loadError = context.l10n.citiesLoadError;
      });
      _restoreSelection();
    }
  }

  void _restoreSelection() {
    final data = context.read<RegisterCubit>().state.data;
    if (data.cityId == null || _cities.isEmpty) return;
    final city = _cities.where((c) => c.id == data.cityId).firstOrNull;
    if (city == null) return;
    final district = data.districtId == null
        ? null
        : city.districts.where((d) => d.id == data.districtId).firstOrNull;
    setState(() {
      _city = city;
      _district = district;
    });
  }

  bool get _filled =>
      _city != null && _district != null && _address.text.trim().isNotEmpty;

  bool _validate() {
    final l10n = context.l10n;
    setState(() {
      _cityError = _city == null ? l10n.cityRequired : null;
      _districtError = _district == null ? l10n.districtRequired : null;
      _addressError = _address.text.trim().isEmpty
          ? l10n.addressLineRequired
          : null;
    });
    return _cityError == null &&
        _districtError == null &&
        _addressError == null;
  }

  Future<void> _submit() async {
    if (retryBlocked(
      'register',
      context.read<RegisterCubit>().state.data.phone,
    )) {
      return;
    }
    if (!_validate()) return;
    final cubit = context.read<RegisterCubit>();
    cubit.update(
      cubit.state.data.copyWith(
        cityId: _city!.id,
        districtId: _district!.id,
        residenceAddress: _address.text.trim(),
        addressLine: _address.text.trim(),
      ),
    );
    await cubit.submit();
    if (!mounted) return;
    final state = cubit.state;
    if (state.submission == RegisterSubmission.success) {
      // No waiting screen (Ahmed, 2026-12-31): sign in with the
      // credentials just registered and enter the normal app,
      // disabled while pending except notifications, the
      // account-edit request and the saved address. If the
      // automatic sign-in fails, the root gate is the login
      // screen and the customer signs in manually.
      setState(() => _entering = true);
      final auth = context.read<AuthCubit>();
      final navigator = Navigator.of(context);
      await auth.login(
        phone: state.data.phone,
        password: state.data.password,
      );
      navigator.popUntil((route) => route.isFirst);
    } else if (state.submission == RegisterSubmission.failure) {
      if ((state.retryAfterSeconds ?? 0) > 0) {
        // Temporary block: stay on this screen with the live
        // countdown and grey button — no dialog, no bounce back
        // to step 1.
        startRetryCountdown(
          'register',
          state.data.phone,
          state.retryAfterSeconds,
        );
        return;
      }
      final lines = <String>[
        if (state.error != null) state.error!,
        for (final entry in state.fieldErrors.entries)
          for (final message in entry.value) message,
      ];
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(context.l10n.registerTitle),
          content: Text(lines.join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.ok),
            ),
          ],
        ),
      );
      if (!mounted) return;
      cubit.resetSubmission();
      // Back to the first step so the rejected fields can be
      // fixed; everything typed so far is kept in the cubit.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<RegisterCubit, RegisterState>(
      builder: (context, state) {
        final submitting =
            state.submission == RegisterSubmission.submitting || _entering;
        final retryRemainingSeconds = retryRemaining(
          'register',
          state.data.phone,
        );
        return AuthCard(
          title: l10n.addressTitle,
          children: [
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_loadError != null && _cities.isEmpty)
              AppErrorView(message: _loadError!, onRetry: _loadCities)
            else ...[
              BuildDropdown(
                label: l10n.cityLabel,
                hintText: l10n.choosePlaceholder,
                items: _cities.map((c) => c.displayName).toList(),
                value: _city?.displayName,
                errorText: _cityError,
                onChanged: (value) => setState(() {
                  _city = _cities
                      .where((c) => c.displayName == value)
                      .firstOrNull;
                  _district = null;
                  _cityError = null;
                  _districtError = null;
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              BuildDropdown(
                label: l10n.districtLabel,
                hintText: _city == null
                    ? l10n.chooseCityFirst
                    : l10n.choosePlaceholder,
                items: _city == null
                    ? []
                    : _city!.districts.map((d) => d.displayName).toList(),
                value: _district?.displayName,
                errorText: _districtError,
                onChanged: (value) => setState(() {
                  _district = _city?.districts
                      .where((d) => d.displayName == value)
                      .firstOrNull;
                  _districtError = null;
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              BuildInput(
                label: l10n.addressLineLabel,
                controller: _address,
                errorText: _addressError,
                onChanged: (_) => setState(() => _addressError = null),
              ),
              if (retryRemainingSeconds > 0) ...[
                const SizedBox(height: AppSpacing.md),
                RetryCountdownText(remainingSeconds: retryRemainingSeconds),
              ],
              const SizedBox(height: AppSpacing.xl),
              FormButton(
                buttonName: submitting
                    ? l10n.submitting
                    : l10n.createAccountButton,
                functionName:
                    (submitting || !_filled || retryRemainingSeconds > 0)
                    ? null
                    : _submit,
                isLoading: submitting,
              ),
            ],
          ],
        );
      },
    );
  }
}
