import 'package:equatable/equatable.dart';

/// Result of `POST /auth/phone/send-code`: the code itself is never
/// returned — it lives hashed in the DB only. [retryAfterSeconds]
/// is 0 when a fresh code was stored, and the 15-minute wait when
/// the request hit the resend cooldown (the 422 carries it too).
class PhoneCodeSent extends Equatable {
  const PhoneCodeSent({
    required this.retryAfterSeconds,
    required this.expiresInSeconds,
  });

  final int retryAfterSeconds;
  final int expiresInSeconds;

  factory PhoneCodeSent.fromJson(Map<String, dynamic> json) => PhoneCodeSent(
    retryAfterSeconds: (json['retry_after_seconds'] as num?)?.toInt() ?? 0,
    expiresInSeconds: (json['expires_in_seconds'] as num?)?.toInt() ?? 900,
  );

  @override
  List<Object?> get props => [retryAfterSeconds, expiresInSeconds];
}

/// Result of `POST /auth/phone/verify`: the short-lived token
/// `POST /register` requires (`phone_verification_token`, 30 min).
class PhoneVerificationToken extends Equatable {
  const PhoneVerificationToken({
    required this.token,
    required this.expiresInSeconds,
  });

  final String token;
  final int expiresInSeconds;

  factory PhoneVerificationToken.fromJson(Map<String, dynamic> json) =>
      PhoneVerificationToken(
        token: json['verification_token']?.toString() ?? '',
        expiresInSeconds: (json['expires_in_seconds'] as num?)?.toInt() ?? 1800,
      );

  @override
  List<Object?> get props => [token, expiresInSeconds];
}
