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
    this.resendBlockedByLimit = false,
    this.retryAvailableAt,
    this.codeExpiresInSeconds,
    this.codeExpiresAt,
    this.token,
  });

  final PhoneVerificationStatus status;
  final String? error;
  final Map<String, List<String>> fieldErrors;
  final int wrongAttempts;
  final bool codeLocked;

  /// When the resend button turns green again.
  final DateTime? resendAvailableAt;

  /// True when the resend wait came from a backend 429 (shown
  /// as the plain «تم إيقاف المحاولات مؤقتاً…» countdown), as
  /// opposed to the normal cooldown after a successful send.
  final bool resendBlockedByLimit;

  /// When confirming the code is allowed again after a backend
  /// 429 on verify; the confirm button stays grey until then.
  final DateTime? retryAvailableAt;

  /// How long the current code stays valid (seconds, from the
  /// backend — 15 minutes).
  final int? codeExpiresInSeconds;

  /// Absolute moment the current code stops being accepted,
  /// for the live expiry countdown on the code screen.
  final DateTime? codeExpiresAt;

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

  /// Seconds until the current code expires (null = unknown,
  /// e.g. restored session; 0 = expired).
  int? codeExpirySeconds(DateTime now) {
    final at = codeExpiresAt;
    if (at == null) return null;
    final ms = at.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
  }

  bool get canResend => codeLocked || resendDelaySeconds(DateTime.now()) == 0;

  /// Seconds left before confirming is allowed (0 = allowed).
  int verifyDelaySeconds(DateTime now) {
    final at = retryAvailableAt;
    if (at == null) return 0;
    final ms = at.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
  }

  PhoneVerificationState copyWith({
    PhoneVerificationStatus? status,
    String? error,
    Map<String, List<String>>? fieldErrors,
    int? wrongAttempts,
    bool? codeLocked,
    DateTime? resendAvailableAt,
    bool? resendBlockedByLimit,
    DateTime? retryAvailableAt,
    int? codeExpiresInSeconds,
    DateTime? codeExpiresAt,
    PhoneVerificationToken? token,
  }) => PhoneVerificationState(
    status: status ?? this.status,
    error: error,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    wrongAttempts: wrongAttempts ?? this.wrongAttempts,
    codeLocked: codeLocked ?? this.codeLocked,
    resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
    resendBlockedByLimit: resendBlockedByLimit ?? this.resendBlockedByLimit,
    retryAvailableAt: retryAvailableAt ?? this.retryAvailableAt,
    codeExpiresInSeconds: codeExpiresInSeconds ?? this.codeExpiresInSeconds,
    codeExpiresAt: codeExpiresAt ?? this.codeExpiresAt,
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
    resendBlockedByLimit,
    retryAvailableAt,
    codeExpiresInSeconds,
    codeExpiresAt,
    token,
  ];
}
