import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/errors/retry_block_store.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_lottie.dart';
import '../../cubit/phone_verification_cubit.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/build_input.dart';
import '../../widgets/form_button.dart';
import '../../widgets/retry_countdown.dart';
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
  const VerifyScreen({super.key, this.initialCodeSent = false});

  /// True when the register screen already sent the code (or a
  /// resend wait is already running) before navigating here, so
  /// this screen must not fire another send-code call on open.
  final bool initialCodeSent;

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _code = TextEditingController();
  Timer? _ticker;
  bool _sent = false;
  String? _localCodeError;

  @override
  void initState() {
    super.initState();
    // Request the first code as soon as the screen opens —
    // unless the previous screen already sent it, or a persisted
    // block (resend cooldown or a 429) is still running for this
    // phone, in which case its countdown resumes and no new
    // send-code call is fired.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _sent) return;
      _sent = true;
      final phone = context.read<RegisterCubit>().state.data.phone;
      final cubit = context.read<PhoneVerificationCubit>();
      final resendUntil = await RetryBlockStore.load('otp_resend', phone);
      final verifyUntil = await RetryBlockStore.load('otp_verify', phone);
      if (!mounted) return;
      if (resendUntil != null || verifyUntil != null) {
        cubit.restoreBlocks(
          resendUntil: resendUntil,
          verifyUntil: verifyUntil,
        );
      }
      if (widget.initialCodeSent ||
          resendUntil != null ||
          verifyUntil != null) {
        return;
      }
      cubit.sendCode(phone);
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
    final trimmed = _code.text.trim();
    if (trimmed.isEmpty || trimmed.length != 6) {
      setState(() => _localCodeError = context.l10n.phoneVerifyHint);
      return;
    }
    setState(() => _localCodeError = null);

    final phone = context.read<RegisterCubit>().state.data.phone;
    final cubit = context.read<PhoneVerificationCubit>();
    await cubit.verifyCode(phone: phone, code: trimmed);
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
    setState(() => _localCodeError = null);
    final phone = context.read<RegisterCubit>().state.data.phone;
    await context.read<PhoneVerificationCubit>().sendCode(phone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final phone = context.read<RegisterCubit>().state.data.phone;
    return BlocBuilder<PhoneVerificationCubit, PhoneVerificationState>(
      builder: (context, state) {
        final sending = state.status == PhoneVerificationStatus.sending;
        final verifying = state.status == PhoneVerificationStatus.verifying;
        final canResend = state.canResend && !sending;
        final delay = state.resendDelaySeconds(DateTime.now());
        final verifyDelay = state.verifyDelaySeconds(DateTime.now());
        final attemptsLeft =
            PhoneVerificationCubit.maxWrongAttempts - state.wrongAttempts;
        // While a 429 block counts down, the live countdown
        // text below replaces the static error (its number
        // would go stale within a second).
        final codeError = verifyDelay > 0
            ? _localCodeError
            : _localCodeError ?? state.errorFor('code') ?? state.error;
        return AuthCard(
          title: l10n.phoneVerifyTitle,
          children: [
            const Center(
              child: AppLottie(
                asset: AppLottieAssets.phoneVerification,
                size: 120,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.phoneVerifyHint, style: context.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              Formatters.yemeniPhone(phone),
              textAlign: TextAlign.center,
              // A phone number always reads left-to-right, even in
              // this RTL screen — otherwise the spaced groups
              // (`777 000 000`) visually swap places.
              textDirection: TextDirection.ltr,
              style: context.textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (sending)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  l10n.phoneCodeSending,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium,
                ),
              ),
            BuildInput(
              label: l10n.verifyCodeLabel,
              controller: _code,
              keyboardType: TextInputType.number,
              errorText: codeError,
              onChanged: (_) {
                if (_localCodeError != null || codeError != null) {
                  setState(() => _localCodeError = null);
                }
              },
            ),
            if (state.wrongAttempts > 0 &&
                !state.codeLocked &&
                verifyDelay == 0) ...[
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
            if (verifyDelay > 0) ...[
              const SizedBox(height: AppSpacing.md),
              RetryCountdownText(remainingSeconds: verifyDelay),
            ] else if (state.resendBlockedByLimit && delay > 0) ...[
              const SizedBox(height: AppSpacing.md),
              RetryCountdownText(remainingSeconds: delay),
            ],
            const SizedBox(height: AppSpacing.xl),
            FormButton(
              buttonName: verifying ? l10n.phoneVerifying : l10n.confirm,
              // Grey while verifying or while the 429 block on
              // confirming counts down; re-enabled at zero.
              functionName: (verifying || verifyDelay > 0)
                  ? null
                  : _confirm,
              isLoading: verifying,
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: canResend ? _resend : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: AppColors.white,
                  disabledBackgroundColor:
                      theme.colorScheme.surfaceContainerLow,
                  disabledForegroundColor: theme.colorScheme.onSurfaceVariant,
                  minimumSize: const Size.fromHeight(50),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.borderLg,
                  ),
                ),
                child: Text(
                  // While a (re)send is in flight the button must
                  // say so — never a frozen «إعادة الإرسال بعد
                  // 0:00»: after a failed first send there is no
                  // cooldown deadline yet, so the delay is 0 while
                  // `sending` disables the button.
                  sending
                      ? l10n.phoneCodeSending
                      : canResend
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
