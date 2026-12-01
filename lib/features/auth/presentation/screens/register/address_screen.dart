import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/build_dropdown.dart';
import '../../widgets/build_input.dart';
import '../../widgets/form_button.dart';
import 'register_waiting_screen.dart';

/// Registration step 4 (Ahmed's screen): city, district and the
/// current address. «إنشاء الحساب» here is the real submission:
/// the [RegisterCubit] sends everything to POST /register. The
/// address values themselves are part of his design but are not
/// in the backend's RegisterRequest yet, so they are kept in
/// the form state only (the backend's CustomerResource does have
/// city/district/current_address fields for a future save call).
class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  String? _city;
  String? _district;
  late final _address = TextEditingController(
    text: context.read<RegisterCubit>().state.data.addressLine,
  );

  String? _cityError;
  String? _districtError;
  String? _addressError;

  // His sample lists: districts follow the chosen city.
  static const _districtsByCity = {
    'صنعاء': ['بني الحارث', 'السبعين', 'معين', 'آزال'],
    'تعز': ['القاهرة', 'المظفر', 'صالة', 'التعزية'],
    'عدن': ['المنصورة', 'الشيخ عثمان', 'خور مكسر', 'كريتر'],
    'الحديدة': ['الحوك', 'الميناء', 'الحالي'],
    'إب': ['الظهار', 'المشنة', 'جبلة'],
  };

  @override
  void initState() {
    super.initState();
    final data = context.read<RegisterCubit>().state.data;
    _city = data.city.isEmpty ? null : data.city;
    _district = data.district.isEmpty ? null : data.district;
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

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
    if (!_validate()) return;
    final cubit = context.read<RegisterCubit>();
    cubit.update(
      cubit.state.data.copyWith(
        city: _city,
        district: _district,
        addressLine: _address.text.trim(),
      ),
    );
    await cubit.submit();
    if (!mounted) return;
    final state = cubit.state;
    if (state.submission == RegisterSubmission.success) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RegisterWaitingScreen()),
        (route) => route.isFirst,
      );
    } else if (state.submission == RegisterSubmission.failure) {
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
        final submitting = state.submission == RegisterSubmission.submitting;
        return AuthCard(
          title: l10n.addressTitle,
          children: [
            BuildDropdown(
              label: l10n.cityLabel,
              hintText: l10n.choosePlaceholder,
              items: _districtsByCity.keys.toList(),
              value: _city,
              errorText: _cityError,
              onChanged: (value) => setState(() {
                _city = value;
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
              items: _city == null ? [] : _districtsByCity[_city]!,
              value: _district,
              errorText: _districtError,
              onChanged: (value) => setState(() {
                _district = value;
                _districtError = null;
              }),
            ),
            const SizedBox(height: AppSpacing.md),
            BuildInput(
              label: l10n.addressLineLabel,
              controller: _address,
              errorText: _addressError,
              onChanged: (_) {
                if (_addressError != null) {
                  setState(() => _addressError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            FormButton(
              buttonName: submitting
                  ? l10n.submitting
                  : l10n.createAccountButton,
              functionName: submitting ? () {} : _submit,
              isLoading: submitting,
            ),
          ],
        );
      },
    );
  }
}
