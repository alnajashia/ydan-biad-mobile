import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_enums.dart';
import '../../../../../core/errors/error_messages.dart';
import '../../../../../core/errors/retry_block_store.dart';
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
/// values in the [RegisterCubit], asks the backend to send the
/// phone code, and only then moves to the code step — so a
/// number that already has an account is refused here, on the
/// phone field, instead of after the user waits for a code that
/// will never come.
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
  String? _nameError;
  String? _phoneError;
  String? _passwordError;
  String? _genderError;
  String? _termsError;
  bool _checkingPhone = false;
  bool _phoneAlreadyRegistered = false;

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

  bool get _filled =>
      _name.text.trim().isNotEmpty &&
      _phone.text.trim().isNotEmpty &&
      _password.text.isNotEmpty &&
      _gender != null &&
      _agreeTerms;

  Future<void> _next() async {
    if (_checkingPhone || !_validate()) return;
    final cubit = context.read<RegisterCubit>();
    final phone = _phone.text.trim();
    final previousPhone = cubit.state.data.phone;
    cubit.update(
      cubit.state.data.copyWith(
        fullName: _name.text.trim(),
        phone: phone,
        password: _password.text,
        gender: _gender,
      ),
    );
    final phoneCubit = context.read<PhoneVerificationCubit>();

    void openVerify() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider.value(value: cubit),
              BlocProvider.value(value: phoneCubit),
            ],
            child: const VerifyScreen(initialCodeSent: true),
          ),
        ),
      );
    }

    final samePhone =
        previousPhone.isNotEmpty &&
        RetryBlockStore.normalizePhone(previousPhone) ==
            RetryBlockStore.normalizePhone(phone);
    if (previousPhone.isNotEmpty && !samePhone) {
      // A different number starts a fresh verification: the old
      // number's code, attempts and resend wait do not apply.
      phoneCubit.reset();
    } else if (samePhone &&
        !phoneCubit.state.codeLocked &&
        phoneCubit.state.resendDelaySeconds(DateTime.now()) > 0) {
      // The code for this number was already sent (or a 429 wait
      // is running): return to the code screen, where the live
      // countdown runs, instead of firing another send-code call.
      openVerify();
      return;
    }

    setState(() {
      _checkingPhone = true;
      _phoneAlreadyRegistered = false;
    });
    // A wait persisted from an earlier session (the normal
    // resend cooldown or a 429) resumes on the code screen; no
    // new send-code call is fired while it runs.
    final persistedBlock = await RetryBlockStore.load('otp_resend', phone);
    if (!mounted) return;
    if (persistedBlock != null && !phoneCubit.state.codeLocked) {
      setState(() => _checkingPhone = false);
      openVerify();
      return;
    }
    await phoneCubit.sendCode(phone);
    if (!mounted) return;
    final verifyState = phoneCubit.state;
    setState(() => _checkingPhone = false);

    if (verifyState.status != PhoneVerificationStatus.codeSent) {
      // A 429 wait belongs on the code screen, where its live
      // countdown and grey resend button run — never as a static
      // message here that goes stale within a second.
      if (verifyState.resendBlockedByLimit &&
          verifyState.resendDelaySeconds(DateTime.now()) > 0) {
        openVerify();
        return;
      }
      final msg = verifyState.errorFor('phone') ?? verifyState.error;
      final alreadyRegistered =
          msg != null &&
          (msg.contains('مسجّل مسبقاً') ||
              msg.contains('مسجل مسبقاً') ||
              msg.toLowerCase().contains('already registered') ||
              msg.toLowerCase().contains('already been taken'));
      setState(() {
        _phoneError = msg;
        _phoneAlreadyRegistered = alreadyRegistered;
      });
      return;
    }

    openVerify();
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
          onChanged: (_) => setState(() => _nameError = null),
        ),
        const SizedBox(height: AppSpacing.md),
        BuildInput(
          label: l10n.phoneLabel,
          controller: _phone,
          keyboardType: TextInputType.phone,
          errorText: _phoneError,
          onChanged: (_) => setState(() {
            _phoneError = null;
            _phoneAlreadyRegistered = false;
          }),
        ),
        if (_phoneAlreadyRegistered)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                ErrorMessageLocale.pick(
                  'تسجيل الدخول بهذا الرقم',
                  'Log in with this number',
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        BuildInput(
          label: l10n.passwordLabel,
          controller: _password,
          isPassword: true,
          errorText: _passwordError,
          onChanged: (_) => setState(() => _passwordError = null),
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
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const TermsScreen())),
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
        FormButton(
          buttonName: l10n.next,
          functionName: (_filled && !_checkingPhone) ? _next : null,
          isLoading: _checkingPhone,
        ),
      ],
    );
  }
}
