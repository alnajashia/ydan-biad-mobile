import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_enums.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/app_validators.dart';
import '../../cubit/phone_verification_cubit.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/build_input.dart';
import '../../widgets/form_button.dart';
import '../../widgets/gender_option.dart';
import 'verify_screen.dart';
import 'terms_screen.dart';

/// Registration step 1 (Ahmed's screen): full name, phone,
/// password, gender and the terms checkbox. «التالي» stores the
/// values in the [RegisterCubit] and moves to the code step —
/// nothing is sent to the server until the last step submits.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final _name = TextEditingController(
    text: context.read<RegisterCubit>().state.data.fullName,
  );
  late final _phone = TextEditingController(
    text: context.read<RegisterCubit>().state.data.phone,
  );
  late final _password = TextEditingController(
    text: context.read<RegisterCubit>().state.data.password,
  );

  Gender? _gender;
  bool _agreeTerms = false;
  bool _showPassword = false;
  String? _nameError;
  String? _phoneError;
  String? _passwordError;
  String? _genderError;
  String? _termsError;

  @override
  void initState() {
    super.initState();
    _gender = context.read<RegisterCubit>().state.data.gender;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validate() {
    final l10n = context.l10n;
    setState(() {
      _nameError = _name.text.trim().isEmpty ? l10n.nameRequired : null;
      _phoneError = _phone.text.trim().isEmpty
          ? l10n.phoneRequired
          : (AppValidators.normalizeYemeniPhone(_phone.text) == null
                ? l10n.invalidPhone
                : null);
      _passwordError = _password.text.isEmpty
          ? l10n.passwordRequired
          : (_password.text.length < 8 ? l10n.passwordTooShort : null);
      _genderError = _gender == null ? l10n.genderRequired : null;
      _termsError = !_agreeTerms ? l10n.termsRequired : null;
    });
    return _nameError == null &&
        _phoneError == null &&
        _passwordError == null &&
        _genderError == null &&
        _termsError == null;
  }

  void _next() {
    if (!_validate()) return;
    final cubit = context.read<RegisterCubit>();
    cubit.update(
      cubit.state.data.copyWith(
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        password: _password.text,
        gender: _gender,
      ),
    );
    final phoneCubit = context.read<PhoneVerificationCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cubit),
            BlocProvider.value(value: phoneCubit),
          ],
          child: const VerifyScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthCard(
      title: l10n.registerTitle,
      children: [
        BuildInput(
          label: l10n.fullNameLabel,
          controller: _name,
          errorText: _nameError,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        BuildInput(
          label: l10n.phoneLabel,
          controller: _phone,
          keyboardType: TextInputType.phone,
          errorText: _phoneError,
          onChanged: (_) {
            if (_phoneError != null) setState(() => _phoneError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        BuildInput(
          label: l10n.passwordLabel,
          controller: _password,
          obscureText: !_showPassword,
          errorText: _passwordError,
          onChanged: (_) {
            if (_passwordError != null) {
              setState(() => _passwordError = null);
            }
          },
          suffixIcon: IconButton(
            icon: Icon(_showPassword ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _showPassword = !_showPassword),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            GenderOption(
              label: l10n.genderMale,
              isSelected: _gender == Gender.male,
              onTap: () => setState(() {
                _gender = Gender.male;
                _genderError = null;
              }),
            ),
            const SizedBox(width: AppSpacing.xl),
            GenderOption(
              label: l10n.genderFemale,
              isSelected: _gender == Gender.female,
              onTap: () => setState(() {
                _gender = Gender.female;
                _genderError = null;
              }),
            ),
          ],
        ),
        if (_genderError != null)
          Text(
            _genderError!,
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.error,
            ),
          ),
        Row(
          children: [
            Checkbox(
              value: _agreeTerms,
              activeColor: AppColors.primary,
              onChanged: (value) => setState(() {
                _agreeTerms = value ?? false;
                _termsError = null;
              }),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TermsScreen()),
                ),
                child: RichText(
                  text: TextSpan(
                    style: context.textTheme.bodyLarge,
                    children: [
                      TextSpan(text: '${l10n.agreeTermsPrefix} '),
                      TextSpan(
                        text: l10n.termsWord,
                        style: const TextStyle(
                          color: AppColors.primary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_termsError != null)
          Text(
            _termsError!,
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.error,
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        FormButton(buttonName: l10n.next, functionName: _next),
      ],
    );
  }
}
