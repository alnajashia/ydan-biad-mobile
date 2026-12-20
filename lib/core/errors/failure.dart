import 'package:equatable/equatable.dart';

/// User-facing error type returned by repositories via `Result`.
/// [message] is always a safe, display-ready string in the
/// current UI language (Arabic by default).
class Failure extends Equatable {
  const Failure(
    this.message, {
    this.fieldErrors = const {},
    this.retryAfterSeconds,
    this.code,
  });

  final String message;
  final Map<String, List<String>> fieldErrors;

  /// Seconds to wait before retrying (phone-code resend
  /// cooldown from a 422), when the backend supplied one.
  final int? retryAfterSeconds;

  /// Stable machine code for a known refusal (e.g.
  /// `phone_already_registered`), when the backend sent one.
  final String? code;

  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  @override
  List<Object?> get props => [message, fieldErrors, retryAfterSeconds, code];
}

class ServerFailure extends Failure {
  const ServerFailure(
    super.message, {
    super.fieldErrors,
    super.retryAfterSeconds,
    super.code,
  });
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message);
}
