import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/network/session_guard.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/enter_guest_usecase.dart';
import '../../domain/usecases/exit_guest_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';

part 'auth_state.dart';

/// Owns the session for the whole app: restore at start, login,
/// guest mode, logout. The root gate listens to it.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._restoreSession,
    this._login,
    this._logout,
    this._enterGuest,
    this._exitGuest,
  ) : super(const AuthUnknown());

  final RestoreSessionUseCase _restoreSession;
  final LoginUseCase _login;
  final LogoutUseCase _logout;
  final EnterGuestUseCase _enterGuest;
  final ExitGuestUseCase _exitGuest;

  AppUser? get currentUser => switch (state) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  bool get isGuest => state is AuthGuest;

  /// Called once at app start (after the onboarding check).
  Future<void> appStarted() async {
    AppUser? user;
    try {
      final restored = await _restoreSession(const NoParams());
      user = restored.valueOrNull;
    } catch (_) {
      // Restoration must never trap the app before first paint:
      // any failure simply means "signed out".
      user = null;
    }
    if (user != null) {
      SessionGuard.reset();
      emit(AuthAuthenticated(user));
      return;
    }
    // Suspended while restoring: keep the «تم إيقاف حسابك» notice
    // instead of overwriting it with a plain signed-out state.
    if (SessionGuard.isLatched) {
      emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
      return;
    }
    // No session: a remembered guest choice reopens as guest.
    emit(const AuthUnauthenticated());
  }

  /// Used by the gate when a previous guest choice exists.
  Future<void> restoreGuest() async => emit(const AuthGuest());

  Future<void> login({required String phone, required String password}) async {
    final current = state;
    if (current is AuthUnauthenticated && current.submitting) return;
    emit(const AuthUnauthenticated(submitting: true));
    final result = await _login(LoginParams(phone: phone, password: password));
    result.fold(
      (failure) => emit(
        AuthUnauthenticated(
          error: failure.message,
          fieldErrors: failure.fieldErrors,
          retryAfterSeconds: failure.retryAfterSeconds,
        ),
      ),
      (user) {
        SessionGuard.reset();
        emit(AuthAuthenticated(user));
      },
    );
  }

  /// The account was suspended mid-session: clear the whole
  /// session (tokens + cached user) and land on the login screen
  /// showing «تم إيقاف حسابك» (English UI: its equivalent).
  Future<void> accountSuspended() async {
    await _logout(const NoParams());
    emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
  }

  /// Clears a shown login error as soon as the user edits the
  /// form, so a stale refusal never sits above corrected input.
  void clearLoginError() {
    final current = state;
    if (current is AuthUnauthenticated &&
        !current.submitting &&
        (current.error != null || current.fieldErrors.isNotEmpty)) {
      // Keep the 429 wait: editing the form must not cancel the
      // countdown the screen is running for this phone.
      emit(AuthUnauthenticated(retryAfterSeconds: current.retryAfterSeconds));
    }
  }

  Future<void> enterGuest() async {
    await _enterGuest(const NoParams());
    emit(const AuthGuest());
  }

  bool _leaving = false;

  Future<void> logout() async {
    if (_leaving) return;
    _leaving = true;
    try {
      await _logout(const NoParams());
    } finally {
      _leaving = false;
    }
    emit(const AuthUnauthenticated());
  }

  /// Leaves guest mode back to the login flow (from the account
  /// tab's «تسجيل الدخول» action).
  Future<void> exitGuestToLogin() async {
    if (_leaving) return;
    _leaving = true;
    try {
      await _exitGuest(const NoParams());
    } finally {
      _leaving = false;
    }
    emit(const AuthUnauthenticated());
  }
}
