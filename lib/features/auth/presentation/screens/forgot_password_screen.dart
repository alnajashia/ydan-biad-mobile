import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/otp_code_field.dart';
import '../../domain/repositories/auth_repository.dart';
import '../widgets/auth_card.dart';
import '../widgets/build_input.dart';
import '../widgets/form_button.dart';
import '../widgets/password_form_widgets.dart';
import '../widgets/retry_countdown.dart';

/// «نسيت كلمة المرور؟» — two steps on one screen, in the same
/// card style as login/registration:
/// 1. the phone number → POST /auth/forgot-password, the backend
///    texts an SMS reset code;
/// 2. the code + a new password (with confirmation, eye toggles)
///    → POST /auth/reset-password, then back to login to sign in
///    with the new password. No session is created here.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialPhone, this.repository});

  /// Prefilled from whatever was typed on the login screen.
  final String? initialPhone;

  /// Test seam; production resolves the repository from DI.
  final AuthRepository? repository;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with RetryCountdownMixin {
  late final _phone = TextEditingController(text: widget.initialPhone ?? '');
  final _code = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _codeSent = false;
  bool _submitting = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  String? _generalError;
  String? _infoMessage;

  /// Field errors by backend key (phone / code / new_password /
  /// new_password_confirmation), from local validation or the server.
  final Map<String, String> _fieldErrors = {};

  AuthRepository get _repository => widget.repository ?? sl<AuthRepository>();

  @override
  void initState() {
    super.initState();
    // Blocks imposed in an earlier visit resume counting down.
    restoreRetryCountdown('forgot_send', _phone.text);
    restoreRetryCountdown('forgot_reset', _phone.text);
  }

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _clearFieldError(String field) {
    // Always rebuild so the button greys/oranges with the form.
    setState(() => _fieldErrors.remove(field));
  }

  bool get _phoneFilled => _phone.text.trim().isNotEmpty;

  /// The backend's only password rule is `min:8|confirmed`
  /// (PasswordController) — no uppercase/lowercase/number
  /// requirements are invented here. Reset is enabled when
  /// the 6-digit code is entered, the new password is at
  /// least 8 characters, and the confirmation matches.
  bool get _codeComplete => _code.text.trim().length == 6;
  bool get _passwordLongEnough => _newPassword.text.length >= 8;
  bool get _resetValid =>
      _codeComplete &&
      _passwordLongEnough &&
      _confirmPassword.text == _newPassword.text;

  void _showFailure(
    String message,
    Map<String, List<String>> fieldErrors, {
    String? retryAction,
    int? retryAfterSeconds,
  }) {
    if (retryAction != null) {
      startRetryCountdown(retryAction, _phone.text, retryAfterSeconds);
    }
    setState(() {
      _submitting = false;
      _fieldErrors
        ..clear()
        ..addEntries(
          fieldErrors.entries
              .where((e) => e.value.isNotEmpty)
              .map((e) => MapEntry(e.key, e.value.first)),
        );
      // The banner only repeats what the fields do not already say.
      _generalError = _fieldErrors.isEmpty ? message : null;
    });
  }

  Future<void> _sendCode() async {
    if (_submitting || retryBlocked('forgot_send', _phone.text)) return;
    final l10n = context.l10n;
    final phone = _phone.text.trim();
    final phoneError = phone.isEmpty
        ? l10n.phoneRequired
        : (AppValidators.normalizeYemeniPhone(phone) == null
              ? l10n.invalidPhone
              : null);
    if (phoneError != null) {
      setState(() {
        _fieldErrors['phone'] = phoneError;
        _generalError = null;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _generalError = null;
      _fieldErrors.clear();
    });
    final result = await _repository.forgotPassword(phone: phone);
    if (!mounted) return;
    result.fold(
      (failure) => _showFailure(
        failure.message,
        failure.fieldErrors,
        retryAction: 'forgot_send',
        retryAfterSeconds: failure.retryAfterSeconds,
      ),
      (message) {
        setState(() {
          _submitting = false;
          _codeSent = true;
          _infoMessage = message ?? l10n.resetCodeSent;
        });
      },
    );
  }

  Future<void> _resetPassword() async {
    if (_submitting || retryBlocked('forgot_reset', _phone.text)) return;
    final l10n = context.l10n;
    final code = _code.text.trim();
    final errors = <String, String>{};
    if (code.isEmpty) {
      errors['code'] = l10n.smsCodeRequired;
    } else if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      errors['code'] = l10n.smsCodeInvalid;
    }
    if (_newPassword.text.isEmpty) {
      errors['new_password'] = l10n.newPasswordRequired;
    } else if (_newPassword.text.length < 8) {
      errors['new_password'] = l10n.newPasswordTooShort;
    }
    if (_confirmPassword.text.isEmpty) {
      errors['new_password_confirmation'] = l10n.confirmPasswordRequired;
    } else if (_confirmPassword.text != _newPassword.text) {
      errors['new_password_confirmation'] = l10n.passwordsDoNotMatch;
    }
    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors
          ..clear()
          ..addAll(errors);
        _generalError = null;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _generalError = null;
      _fieldErrors.clear();
    });
    final result = await _repository.resetPassword(
      phone: _phone.text.trim(),
      code: code,
      password: _newPassword.text,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async => _showFailure(
        failure.message,
        failure.fieldErrors,
        retryAction: 'forgot_reset',
        retryAfterSeconds: failure.retryAfterSeconds,
      ),
      (message) async {
        setState(() => _submitting = false);
        await showPasswordSuccessAndPop(
          context,
          title: l10n.changePasswordTitle,
          message: message ?? l10n.passwordResetSuccess,
          okLabel: l10n.ok,
        );
      },
    );
  }

  Widget _eyeToggle(bool visible, VoidCallback onPressed) {
    return IconButton(
      icon: Icon(visible ? Icons.visibility : Icons.visibility_off),
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sendRetryRemaining = retryRemaining('forgot_send', _phone.text);
    final resetRetryRemaining = retryRemaining('forgot_reset', _phone.text);
    return AuthCard(
      title: l10n.forgotPasswordTitle,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _submitting
                ? null
                : () => Navigator.of(context).maybePop(),
          ),
        ),
        Text(
          l10n.forgotPasswordHint,
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (!_codeSent) ...[
          BuildInput(
            label: l10n.phoneLabel,
            controller: _phone,
            keyboardType: TextInputType.phone,
            errorText: _fieldErrors['phone'],
            onChanged: (value) {
              _clearFieldError('phone');
              restoreRetryCountdown('forgot_send', value);
              restoreRetryCountdown('forgot_reset', value);
            },
          ),
          if (sendRetryRemaining > 0) ...[
            const SizedBox(height: AppSpacing.md),
            RetryCountdownText(remainingSeconds: sendRetryRemaining),
          ] else if (_generalError != null) ...[
            const SizedBox(height: AppSpacing.md),
            PasswordMessageBanner(message: _generalError!),
          ],
          const SizedBox(height: AppSpacing.xl),
          FormButton(
            buttonName: l10n.sendCodeButton,
            functionName:
                (_submitting || !_phoneFilled || sendRetryRemaining > 0)
                ? null
                : _sendCode,
            isLoading: _submitting,
          ),
        ] else ...[
          OtpHeader(
            showLogo: false,
            message: _infoMessage ?? l10n.otpSentToPhone,
            phone: Formatters.yemeniPhone(_phone.text.trim()),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _submitting
                  ? null
                  : () => setState(() {
                      _codeSent = false;
                      _infoMessage = null;
                      _generalError = null;
                      _fieldErrors.clear();
                      _code.clear();
                    }),
              child: Text(l10n.changePhoneNumber),
            ),
          ),
          Text(
            l10n.smsCodeLabel,
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OtpCodeField(
            controller: _code,
            length: 6,
            autofocus: true,
            enabled: !_submitting,
            errorText: _fieldErrors['code'],
            onChanged: (_) => _clearFieldError('code'),
          ),
          if (_codeComplete) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l10n.codeVerified,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          BuildInput(
            label: l10n.newPasswordLabel,
            controller: _newPassword,
            obscureText: !_showNewPassword,
            errorText: _fieldErrors['new_password'],
            onChanged: (_) => _clearFieldError('new_password'),
            suffixIcon: _eyeToggle(
              _showNewPassword,
              () => setState(() => _showNewPassword = !_showNewPassword),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Live checklist with ONLY the backend's actual rule.
          Row(
            children: [
              Icon(
                _passwordLongEnough ? Icons.check_rounded : Icons.close_rounded,
                size: 18,
                color: _passwordLongEnough
                    ? AppColors.success
                    : context.colors.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                l10n.passwordRuleMin8,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: _passwordLongEnough
                      ? AppColors.success
                      : context.colors.onSurfaceVariant,
                  fontWeight: _passwordLongEnough
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          BuildInput(
            label: l10n.confirmPasswordLabel,
            controller: _confirmPassword,
            obscureText: !_showConfirmPassword,
            errorText: _fieldErrors['new_password_confirmation'],
            onChanged: (_) => _clearFieldError('new_password_confirmation'),
            suffixIcon: _eyeToggle(
              _showConfirmPassword,
              () =>
                  setState(() => _showConfirmPassword = !_showConfirmPassword),
            ),
          ),
          if (resetRetryRemaining > 0) ...[
            const SizedBox(height: AppSpacing.md),
            RetryCountdownText(remainingSeconds: resetRetryRemaining),
          ] else if (sendRetryRemaining > 0) ...[
            const SizedBox(height: AppSpacing.md),
            RetryCountdownText(remainingSeconds: sendRetryRemaining),
          ] else if (_generalError != null) ...[
            const SizedBox(height: AppSpacing.md),
            PasswordMessageBanner(message: _generalError!),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: AppButton.secondary(
                  label: l10n.cancel,
                  height: 56,
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).maybePop(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: FormButton(
                  buttonName: l10n.resetPasswordButton,
                  height: 56,
                  // Grey until the code is complete, the
                  // password meets the 8-character minimum and
                  // the confirmation matches; then orange.
                  functionName:
                      (_submitting || !_resetValid || resetRetryRemaining > 0)
                      ? null
                      : _resetPassword,
                  isLoading: _submitting,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                l10n.otpNotReceived,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              TextButton(
                onPressed: (_submitting || sendRetryRemaining > 0)
                    ? null
                    : _sendCode,
                child: Text(
                  sendRetryRemaining > 0
                      ? l10n.phoneResendIn(
                          '${sendRetryRemaining ~/ 60}:${(sendRetryRemaining % 60).toString().padLeft(2, '0')}',
                        )
                      : l10n.resendCodeButton,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
