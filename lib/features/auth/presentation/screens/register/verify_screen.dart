import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../cubit/phone_verification_cubit.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/build_input.dart';
import '../../widgets/form_button.dart';
import 'verify_success_screen.dart';

/// Registration step 2 (Phase 8): the phone verification code.
///
/// Flow, per the owner's quoted rule: the code is stored hashed
/// in the DB (nothing sends an SMS); the user types it here and
/// the backend compares it. A wrong code shows an inline error
/// and the user stays on this screen; after 5 wrong attempts the
/// code locks until a new one is requested. Resend is grey for
/// 15 minutes with a live countdown, then turns green; a resend
/// stores a new code in place of the old one.
class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _code = TextEditingController();
  Timer? _ticker;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    // Request the first code as soon as the screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _sent) return;
      _sent = true;
      final phone = context.read<RegisterCubit>().state.data.phone;
      context.read<PhoneVerificationCubit>().sendCode(phone);
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  String _countdown(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _confirm() async {
    final phone = context.read<RegisterCubit>().state.data.phone;
    final cubit = context.read<PhoneVerificationCubit>();
    if (_code.text.trim().isEmpty) {
      return;
    }
    if (_code.text.trim().length != 6) {
      return;
    }
    await cubit.verifyCode(phone: phone, code: _code.text.trim());
    if (!mounted) return;
    final state = cubit.state;
    if (state.status == PhoneVerificationStatus.verified &&
        state.token != null) {
      final register = context.read<RegisterCubit>();
      register.update(
        register.state.data.copyWith(
          phoneVerificationToken: state.token!.token,
        ),
      );
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: register,
            child: const VerifySuccessScreen(),
          ),
        ),
      );
    }
  }

  Future<void> _resend() async {
    final phone = context.read<RegisterCubit>().state.data.phone;
    await context.read<PhoneVerificationCubit>().sendCode(phone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final phone = context.read<RegisterCubit>().state.data.phone;
    return BlocBuilder<PhoneVerificationCubit, PhoneVerificationState>(
      builder: (context, state) {
        final sending = state.status == PhoneVerificationStatus.sending;
        final verifying = state.status == PhoneVerificationStatus.verifying;
        final canResend = state.canResend && !sending;
        final delay = state.resendDelaySeconds(DateTime.now());
        final attemptsLeft =
            PhoneVerificationCubit.maxWrongAttempts - state.wrongAttempts;
        final codeError = state.errorFor('code') ?? state.error;
        return AuthCard(
          title: l10n.phoneVerifyTitle,
          children: [
            Text(l10n.phoneVerifyHint, style: context.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              Formatters.yemeniPhone(phone),
              textAlign: TextAlign.center,
              style: context.textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (sending)
              Text(l10n.phoneCodeSending, style: context.textTheme.bodyMedium),
            BuildInput(
              label: l10n.verifyCodeLabel,
              controller: _code,
              keyboardType: TextInputType.number,
              errorText: codeError,
              onChanged: (_) {
                if (codeError != null) setState(() {});
              },
            ),
            if (state.wrongAttempts > 0 && !state.codeLocked) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.phoneAttemptsLeft(attemptsLeft),
                style: context.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
            if (state.codeLocked) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.phoneTooManyAttempts,
                style: context.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FormButton(
              buttonName: verifying ? l10n.phoneVerifying : l10n.confirm,
              functionName: verifying ? () {} : _confirm,
              isLoading: verifying,
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: canResend ? _resend : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: canResend
                      ? AppColors.secondaryDark
                      : context.theme.colorScheme.onSurfaceVariant,
                  side: BorderSide(
                    color: canResend
                        ? AppColors.secondary
                        : context.theme.colorScheme.outlineVariant,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  canResend
                      ? l10n.phoneResend
                      : l10n.phoneResendIn(_countdown(delay)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
