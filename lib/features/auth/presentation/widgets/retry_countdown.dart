import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/retry_block_store.dart';
import '../../../../core/theme/app_colors.dart';

/// Live per-second countdown for a temporary attempt block
/// (HTTP 429), shared by the login, registration, OTP and
/// forgot-password screens.
///
/// The block is keyed by action + phone number and persisted via
/// [RetryBlockStore], so leaving the screen and returning does
/// not reset it, and typing a different phone number is not
/// blocked by another number's limit. The screen disables its
/// submit/resend button (grey) while [retryBlocked] is true and
/// shows [RetryCountdownText]; both re-enable at zero.
mixin RetryCountdownMixin<T extends StatefulWidget> on State<T> {
  final Map<String, DateTime> _retryUntil = {};
  final Map<String, String> _retryPhone = {};
  final Set<String> _retryRestored = {};
  Timer? _retryTicker;

  int retryRemaining(String action, String phone) {
    if (RetryBlockStore.normalizePhone(phone) != _retryPhone[action]) {
      return 0;
    }
    return RetryBlockStore.remainingSeconds(_retryUntil[action]);
  }

  bool retryBlocked(String action, String phone) =>
      retryRemaining(action, phone) > 0;

  /// Starts the countdown from a backend 429 wait.
  void startRetryCountdown(String action, String phone, int? seconds) {
    if (seconds == null || seconds <= 0) return;
    _retryPhone[action] = RetryBlockStore.normalizePhone(phone);
    _retryUntil[action] = DateTime.now().add(Duration(seconds: seconds));
    unawaited(RetryBlockStore.save(action, phone, seconds));
    _ensureRetryTicker();
    if (mounted) setState(() {});
  }

  /// Restores a persisted block for this phone + action (once
  /// per phone), e.g. when the screen opens or the phone is
  /// typed again.
  Future<void> restoreRetryCountdown(String action, String phone) async {
    final normalized = RetryBlockStore.normalizePhone(phone);
    if (normalized.isEmpty) return;
    if (!_retryRestored.add('$action:$normalized')) return;
    final until = await RetryBlockStore.load(action, phone);
    if (until == null || !mounted) return;
    if (RetryBlockStore.remainingSeconds(until) <= 0) return;
    _retryPhone[action] = normalized;
    _retryUntil[action] = until;
    _ensureRetryTicker();
    setState(() {});
  }

  void _ensureRetryTicker() {
    _retryTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _retryTicker?.cancel();
        _retryTicker = null;
        return;
      }
      // Rebuild every second so the message counts down and the
      // button re-enables exactly at zero, then stop ticking.
      setState(() {});
      final anyActive = _retryUntil.values.any(
        (until) => RetryBlockStore.remainingSeconds(until) > 0,
      );
      if (!anyActive) {
        _retryTicker?.cancel();
        _retryTicker = null;
      }
    });
  }

  @override
  void dispose() {
    _retryTicker?.cancel();
    super.dispose();
  }
}

/// «تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 37 ثانيةً» —
/// updated by the parent every second; hidden at zero.
class RetryCountdownText extends StatelessWidget {
  const RetryCountdownText({super.key, required this.remainingSeconds});

  final int remainingSeconds;

  @override
  Widget build(BuildContext context) {
    if (remainingSeconds <= 0) return const SizedBox.shrink();
    return Text(
      ErrorMessages.tooManyRequestsWait(remainingSeconds),
      textAlign: TextAlign.center,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.error),
    );
  }
}
