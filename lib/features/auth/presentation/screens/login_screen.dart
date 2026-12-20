import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/phone_verification_cubit.dart';
import '../cubit/register_cubit.dart';
import '../widgets/auth_card.dart';
import '../widgets/build_input.dart';
import '../widgets/form_button.dart';
import '../widgets/retry_countdown.dart';
import 'forgot_password_screen.dart';
import 'register/customer_register.dart';
import 'register/terms_screen.dart';

/// The login screen — built in the same card style as Ahmed's
/// registration screens: phone + password (with the eye toggle),
/// a link into the registration flow, and «المتابعة كضيف» (skip)
/// which opens the shell in guest mode.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with RetryCountdownMixin {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String? _phoneError;
  String? _passwordError;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    if (retryBlocked('login', _phone.text)) return;
    final l10n = context.l10n;
    setState(() {
      _phoneError = _phone.text.trim().isEmpty
          ? l10n.phoneRequired
          : (AppValidators.normalizeYemeniPhone(_phone.text) == null
                ? l10n.invalidPhone
                : null);
      _passwordError = _password.text.isEmpty ? l10n.passwordRequired : null;
    });
    if (_phoneError != null || _passwordError != null) return;
    context.read<AuthCubit>().login(
      phone: _phone.text.trim(),
      password: _password.text,
    );
  }

  void _openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => sl<RegisterCubit>()),
            BlocProvider(create: (_) => sl<PhoneVerificationCubit>()),
          ],
          child: const RegisterScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          current is AuthUnauthenticated &&
          (current.retryAfterSeconds ?? 0) > 0 &&
          (previous is! AuthUnauthenticated ||
              previous.retryAfterSeconds != current.retryAfterSeconds ||
              previous.submitting),
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          startRetryCountdown(
            'login',
            _phone.text,
            state.retryAfterSeconds,
          );
        }
      },
      builder: (context, state) {
        final unauthenticated = state is AuthUnauthenticated
            ? state
            : const AuthUnauthenticated();
        final retryRemainingSeconds = retryRemaining('login', _phone.text);
        return AuthCard(
          title: l10n.loginTitle,
          children: [
            Center(
              child: SvgPicture.asset(
                'assets/images/logo_mark.svg',
                width: 120,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.loginWelcome,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.xl),
            BuildInput(
              label: l10n.phoneLabel,
              controller: _phone,
              keyboardType: TextInputType.phone,
              errorText: _phoneError ?? unauthenticated.errorFor('phone'),
              onChanged: (value) {
                context.read<AuthCubit>().clearLoginError();
                // A block imposed earlier for this number (even
                // in a previous visit) resumes its countdown.
                restoreRetryCountdown('login', value);
                if (_phoneError != null) setState(() => _phoneError = null);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            BuildInput(
              label: l10n.passwordLabel,
              controller: _password,
              isPassword: true,
              errorText: _passwordError ?? unauthenticated.errorFor('password'),
              onChanged: (_) {
                context.read<AuthCubit>().clearLoginError();
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: unauthenticated.submitting
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ForgotPasswordScreen(
                            initialPhone: _phone.text.trim(),
                          ),
                        ),
                      ),
                child: Text(l10n.forgotPasswordLink),
              ),
            ),
            if (retryRemainingSeconds > 0) ...[
              const SizedBox(height: AppSpacing.md),
              RetryCountdownText(remainingSeconds: retryRemainingSeconds),
            ] else if (unauthenticated.error != null &&
                unauthenticated.fieldErrors.isEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                unauthenticated.error!,
                textAlign: TextAlign.center,
                style: context.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FormButton(
              buttonName: l10n.loginButton,
              // Grey and unpressable while the temporary block
              // counts down; re-enabled at zero.
              functionName:
                  (unauthenticated.submitting ||
                      retryRemainingSeconds > 0)
                  ? null
                  : _login,
              isLoading: unauthenticated.submitting,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(l10n.noAccount, style: context.textTheme.bodyMedium),
                TextButton(
                  onPressed: _openRegister,
                  child: Text(l10n.createAccount),
                ),
              ],
            ),
            TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const TermsScreen())),
              child: Text(l10n.termsWord),
            ),
            const Divider(),
            TextButton(
              onPressed: () => context.read<AuthCubit>().enterGuest(),
              child: Text(l10n.continueAsGuest),
            ),
          ],
        );
      },
    );
  }
}
