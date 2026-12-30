import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/services/biometric_login_service.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/repositories/auth_repository.dart';
import '../widgets/build_input.dart';
import '../widgets/form_button.dart';
import '../widgets/password_form_widgets.dart';
import '../../../../core/widgets/app_header.dart';

/// «تغيير كلمة المرور» from the account tab: current password +
/// new password (with confirmation and eye toggles) →
/// POST /me/password. Profile editing itself is
/// untouched — this only rotates the credential.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.repository});

  /// Test seam; production resolves the repository from DI.
  final AuthRepository? repository;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _submitting = false;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  String? _generalError;

  /// Field errors by backend key (current_password / new_password /
  /// new_password_confirmation), from local validation or the server.
  final Map<String, String> _fieldErrors = {};

  AuthRepository get _repository => widget.repository ?? sl<AuthRepository>();

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _clearFieldError(String field) {
    // Always rebuild: the save button turns orange only once
    // every field is filled (grey disabled until then).
    setState(() => _fieldErrors.remove(field));
  }

  bool get _filled =>
      _currentPassword.text.isNotEmpty &&
      _newPassword.text.isNotEmpty &&
      _confirmPassword.text.isNotEmpty;

  Future<void> _changePassword() async {
    if (_submitting) return;
    final l10n = context.l10n;
    final errors = <String, String>{};
    if (_currentPassword.text.isEmpty) {
      errors['current_password'] = l10n.currentPasswordRequired;
    }
    if (_newPassword.text.isEmpty) {
      errors['new_password'] = l10n.newPasswordRequired;
    } else if (_newPassword.text.length < 8) {
      errors['new_password'] = l10n.newPasswordTooShort;
    } else if (_newPassword.text == _currentPassword.text) {
      errors['new_password'] = l10n.passwordSameAsCurrent;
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
    if (sl.isRegistered<BiometricLoginService>()) {
      final ok = await sl<BiometricLoginService>().confirmOperation(
        l10n.biometricConfirmReason,
      );
      if (!mounted) return;
      if (!ok) {
        setState(() => _generalError = l10n.biometricFailed);
        return;
      }
    }
    setState(() {
      _submitting = true;
      _generalError = null;
      _fieldErrors.clear();
    });
    final result = await _repository.changePassword(
      currentPassword: _currentPassword.text,
      password: _newPassword.text,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        setState(() {
          _submitting = false;
          _fieldErrors
            ..clear()
            ..addEntries(
              failure.fieldErrors.entries
                  .where((e) => e.value.isNotEmpty)
                  .map((e) => MapEntry(e.key, e.value.first)),
            );
          _generalError = _fieldErrors.isEmpty ? failure.message : null;
        });
      },
      (message) async {
        setState(() => _submitting = false);
        await showPasswordSuccessAndPop(
          context,
          title: l10n.changePasswordTitle,
          message: message ?? l10n.passwordChangedSuccess,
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
    return Scaffold(
      appBar: AppHeader(title: l10n.changePasswordTitle),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BuildInput(
                label: l10n.currentPasswordLabel,
                controller: _currentPassword,
                obscureText: !_showCurrentPassword,
                errorText: _fieldErrors['current_password'],
                onChanged: (_) => _clearFieldError('current_password'),
                suffixIcon: _eyeToggle(
                  _showCurrentPassword,
                  () => setState(
                    () => _showCurrentPassword = !_showCurrentPassword,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
              const SizedBox(height: AppSpacing.md),
              BuildInput(
                label: l10n.confirmPasswordLabel,
                controller: _confirmPassword,
                obscureText: !_showConfirmPassword,
                errorText: _fieldErrors['new_password_confirmation'],
                onChanged: (_) => _clearFieldError('new_password_confirmation'),
                suffixIcon: _eyeToggle(
                  _showConfirmPassword,
                  () => setState(
                    () => _showConfirmPassword = !_showConfirmPassword,
                  ),
                ),
              ),
              if (_generalError != null) ...[
                const SizedBox(height: AppSpacing.md),
                PasswordMessageBanner(message: _generalError!),
              ],
              const SizedBox(height: AppSpacing.xl),
              FormButton(
                buttonName: l10n.changePasswordButton,
                functionName: (_submitting || !_filled)
                    ? null
                    : _changePassword,
                isLoading: _submitting,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
