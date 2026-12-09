part of 'phone_verification_cubit.dart';

enum PhoneVerificationStatus {
  idle,
  sending,
  codeSent,
  verifying,
  verified,
  failure,
}

class PhoneVerificationState extends Equatable {
  const PhoneVerificationState({
    this.status = PhoneVerificationStatus.idle,
    this.error,
    this.fieldErrors = const {},
    this.wrongAttempts = 0,
    this.codeLocked = false,
    this.resendAvailableAt,
    this.codeExpiresInSeconds,
    this.token,
  });

  final PhoneVerificationStatus status;
  final String? error;
  final Map<String, List<String>> fieldErrors;
  final int wrongAttempts;
  final bool codeLocked;

  /// When the resend button turns green again.
  final DateTime? resendAvailableAt;

  /// How long the current code stays valid (seconds, from the
  /// backend — 15 minutes).
  final int? codeExpiresInSeconds;

  final PhoneVerificationToken? token;

  String? errorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  /// Seconds left before resend is allowed (0 when allowed now).
  /// A locked code may always be re-requested.
  int resendDelaySeconds(DateTime now) {
    if (codeLocked) return 0;
    final at = resendAvailableAt;
    if (at == null) return 0;
    final remaining = at.difference(now).inSeconds;
    return remaining > 0 ? remaining : 0;
  }

  bool get canResend =>
      codeLocked || resendDelaySeconds(DateTime.now()) == 0;

  PhoneVerificationState copyWith({
    PhoneVerificationStatus? status,
    String? error,
    Map<String, List<String>>? fieldErrors,
    int? wrongAttempts,
    bool? codeLocked,
    DateTime? resendAvailableAt,
    int? codeExpiresInSeconds,
    PhoneVerificationToken? token,
  }) => PhoneVerificationState(
    status: status ?? this.status,
    error: error,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    wrongAttempts: wrongAttempts ?? this.wrongAttempts,
    codeLocked: codeLocked ?? this.codeLocked,
    resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
    codeExpiresInSeconds:
        codeExpiresInSeconds ?? this.codeExpiresInSeconds,
    token: token ?? this.token,
  );

  @override
  List<Object?> get props => [
    status,
    error,
    fieldErrors,
    wrongAttempts,
    codeLocked,
    resendAvailableAt,
    codeExpiresInSeconds,
    token,
  ];
}
