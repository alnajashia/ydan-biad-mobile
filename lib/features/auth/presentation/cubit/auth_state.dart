part of 'auth_cubit.dart';

/// Where the app stands authentication-wise. The root gate maps
/// these to: shell (authenticated/guest) or the login flow.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Session restore has not finished yet.
class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final AppUser user;

  @override
  List<Object?> get props => [user];
}

class AuthGuest extends AuthState {
  const AuthGuest();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({
    this.submitting = false,
    this.error,
    this.fieldErrors = const {},
    this.retryAfterSeconds,
  });

  final bool submitting;
  final String? error;
  final Map<String, List<String>> fieldErrors;

  /// Backend 429 wait (`retry_after_seconds`); the login screen
  /// counts it down live and keeps the button grey until zero.
  final int? retryAfterSeconds;

  String? errorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  @override
  List<Object?> get props => [submitting, error, fieldErrors, retryAfterSeconds];
}
