import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/services/biometric_login_service.dart';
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

/// The login screen — built in the same card style as Ahmed's
/// registration screens (modern logo on the card): phone +
/// password (with the eye toggle) and a link into registration.
/// There is no guest entry.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with RetryCountdownMixin {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String? _phoneError;
  String? _passwordError;
  bool _biometricReady = false;
  bool _biometricBusy = false;

  @override
  void initState() {
    super.initState();
    _loadBiometric();
  }

  /// Fingerprint button shows only when the customer enabled
  /// it in settings and this device can do it.
  Future<void> _loadBiometric() async {
    if (!sl.isRegistered<BiometricLoginService>()) return;
    final service = sl<BiometricLoginService>();
    final ready = await service.isEnabled && await service.isAvailable;
    if (mounted && ready) setState(() => _biometricReady = true);
  }

  Future<void> _biometricLogin() async {
    if (_biometricBusy) return;
    setState(() => _biometricBusy = true);
    try {
      final credentials = await sl<BiometricLoginService>().unlock(
        context.l10n.biometricReason,
      );
      if (!mounted) return;
      if (credentials == null) {
        context.showSnackBar(context.l10n.biometricFailed, isError: true);
        return;
      }
      _phone.text = credentials.phone;
      context.read<AuthCubit>().login(
        phone: credentials.phone,
        password: credentials.password,
      );
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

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
          startRetryCountdown('login', _phone.text, state.retryAfterSeconds);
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
                  (unauthenticated.submitting || retryRemainingSeconds > 0)
                  ? null
                  : _login,
              isLoading: unauthenticated.submitting,
            ),
            if (_biometricReady) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: (_biometricBusy || unauthenticated.submitting)
                    ? null
                    : _biometricLogin,
                icon: _biometricBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.fingerprint, size: 24),
                label: Text(l10n.biometricLogin),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.borderPill,
                  ),
                ),
              ),
            ],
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
          ],
        );
      },
    );
  }
}
