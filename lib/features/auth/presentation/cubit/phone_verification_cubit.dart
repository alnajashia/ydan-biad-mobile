import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/retry_block_store.dart';

import '../../domain/entities/phone_verification.dart';
import '../../domain/usecases/send_phone_code_usecase.dart';
import '../../domain/usecases/verify_phone_code_usecase.dart';

part 'phone_verification_state.dart';

/// The pre-registration phone check (Phase 8, spec §3.1):
/// send-code → enter code → verify. The code lives hashed in
/// the DB only; a wrong code shows an inline error and the user
/// stays on the same screen; after 5 wrong attempts the code is
/// locked until a new one is requested; resend is grey for 15
/// minutes, then green.
///
/// The cubit holds the resend deadline as an absolute time so the
/// screen can render a live countdown from it.
class PhoneVerificationCubit extends Cubit<PhoneVerificationState> {
  PhoneVerificationCubit(this._sendCode, this._verifyCode)
    : super(const PhoneVerificationState());

  final SendPhoneCodeUseCase _sendCode;
  final VerifyPhoneCodeUseCase _verifyCode;

  /// The backend's resend interval (15 minutes).
  static const int resendIntervalSeconds = 900;

  /// Wrong attempts before the code locks.
  static const int maxWrongAttempts = 5;

  Future<void> sendCode(String phone) async {
    // One send at a time: a second tap (or the screen's initial
    // request racing a resend) must not fire a parallel
    // send-code call against the throttled endpoint.
    if (state.status == PhoneVerificationStatus.sending) return;
    // A live resend block (normal cooldown or a 429) must not be
    // bypassed by re-entering the screen; a locked code may
    // always be re-requested.
    if (!state.codeLocked &&
        state.resendDelaySeconds(DateTime.now()) > 0) {
      return;
    }
    emit(
      state.copyWith(
        status: PhoneVerificationStatus.sending,
        error: null,
        fieldErrors: const {},
      ),
    );
    final result = await _sendCode(phone);
    result.fold(
      (failure) {
        final retry = failure.retryAfterSeconds;
        if (retry != null && retry > 0) {
          // Persist per phone so leaving/returning keeps the
          // countdown instead of firing another send-code call.
          unawaited(RetryBlockStore.save('otp_resend', phone, retry));
        }
        emit(
          state.copyWith(
            status: PhoneVerificationStatus.failure,
            error: failure.message,
            fieldErrors: failure.fieldErrors,
            resendAvailableAt: retry != null && retry > 0
                ? DateTime.now().add(Duration(seconds: retry!))
                : state.resendAvailableAt,
            resendBlockedByLimit: retry != null && retry > 0
                ? true
                : state.resendBlockedByLimit,
          ),
        );
      },
      (sent) {
        unawaited(
          RetryBlockStore.save('otp_resend', phone, resendIntervalSeconds),
        );
        emit(
          state.copyWith(
            status: PhoneVerificationStatus.codeSent,
            error: null,
            fieldErrors: const {},
            wrongAttempts: 0,
            codeLocked: false,
            resendAvailableAt: DateTime.now().add(
              const Duration(seconds: resendIntervalSeconds),
            ),
            resendBlockedByLimit: false,
            codeExpiresInSeconds: sent.expiresInSeconds,
            codeExpiresAt: DateTime.now().add(
              Duration(seconds: sent.expiresInSeconds),
            ),
          ),
        );
      },
    );
  }

  Future<void> verifyCode({required String phone, required String code}) async {
    if (state.status == PhoneVerificationStatus.verifying ||
        state.status == PhoneVerificationStatus.sending) {
      return;
    }
    if (state.codeLocked) {
      emit(
        state.copyWith(
          status: PhoneVerificationStatus.failure,
          error: 'تجاوزت عدد المحاولات المسموح، اطلب رمزاً جديداً.',
        ),
      );
      return;
    }
    final verifyWait = state.verifyDelaySeconds(DateTime.now());
    if (verifyWait > 0) {
      emit(
        state.copyWith(
          status: PhoneVerificationStatus.failure,
          error: ErrorMessages.tooManyRequestsWait(verifyWait),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        status: PhoneVerificationStatus.verifying,
        error: null,
        fieldErrors: const {},
      ),
    );
    final result = await _verifyCode(
      VerifyPhoneCodeParams(phone: phone, code: code),
    );
    result.fold(
      (failure) {
        final retry = failure.retryAfterSeconds;
        final limited = retry != null && retry > 0;
        if (limited) {
          unawaited(RetryBlockStore.save('otp_verify', phone, retry));
        }
        // A 429 is a temporary block, not a wrong code — it must
        // not consume one of the allowed attempts.
        final attempts = limited
            ? state.wrongAttempts
            : state.wrongAttempts + 1;
        emit(
          state.copyWith(
            status: PhoneVerificationStatus.failure,
            error: failure.message,
            fieldErrors: failure.fieldErrors,
            wrongAttempts: attempts,
            codeLocked: attempts >= maxWrongAttempts,
            retryAvailableAt: limited
                ? DateTime.now().add(Duration(seconds: retry!))
                : state.retryAvailableAt,
          ),
        );
      },
      (token) {
        unawaited(RetryBlockStore.clear('otp_verify', phone));
        emit(
          state.copyWith(
            status: PhoneVerificationStatus.verified,
            error: null,
            fieldErrors: const {},
            token: token,
          ),
        );
      },
    );
  }

  /// Restores persisted blocks when the screen (re)opens, so a
  /// countdown imposed before leaving keeps running.
  void restoreBlocks({DateTime? resendUntil, DateTime? verifyUntil}) {
    emit(
      state.copyWith(
        resendAvailableAt: resendUntil ?? state.resendAvailableAt,
        retryAvailableAt: verifyUntil ?? state.retryAvailableAt,
      ),
    );
  }

  void reset() => emit(const PhoneVerificationState());
}
