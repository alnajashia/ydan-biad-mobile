import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/network/session_guard.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/accept_terms_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/refresh_profile_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';

part 'auth_state.dart';

/// Owns the session for the whole app: restore at start, login,
/// logout, and profile refresh (pending-activation unlock).
/// There is no guest mode. The root gate listens to it.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._restoreSession,
    this._login,
    this._logout,
    this._refreshProfile, {
    AcceptTermsUseCase? acceptTerms,
  }) : _acceptTerms = acceptTerms,
       super(const AuthUnknown());

  final RestoreSessionUseCase _restoreSession;
  final LoginUseCase _login;
  final LogoutUseCase _logout;
  final RefreshProfileUseCase _refreshProfile;
  final AcceptTermsUseCase? _acceptTerms;

  AppUser? get currentUser => switch (state) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  /// Registered, waiting for admin activation: the shell is
  /// open but disabled except notifications, the account-edit
  /// request and the saved saved address.
  bool get isPendingActivation => currentUser?.isPendingActivation ?? false;

  /// Signed in but never agreed to the terms
  /// (`terms_accepted_at` is null): the root gate shows the
  /// non-dismissible terms popup instead of the shell — after
  /// login and on app start with a saved session alike.
  bool get mustAcceptTerms =>
      state is AuthAuthenticated && !(currentUser?.hasAcceptedTerms ?? true);

  bool _acceptingTerms = false;

  /// «أوافق على الشروط والأحكام» in the terms popup:
  /// POST /auth/terms/accept, then the shell opens. Returns
  /// the exact error to show inside the popup on failure
  /// (the popup stays; declining is logging out).
  Future<String?> acceptTerms() async {
    if (_acceptingTerms) return null;
    final accept = _acceptTerms;
    if (accept == null || state is! AuthAuthenticated) {
      return ErrorMessages.unexpected;
    }
    _acceptingTerms = true;
    try {
      final result = await accept(const NoParams());
      return result.fold((failure) => failure.message, (user) {
        SessionGuard.reset();
        emit(AuthAuthenticated(user));
        return null;
      });
    } catch (_) {
      return ErrorMessages.unexpected;
    } finally {
      _acceptingTerms = false;
    }
  }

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
    emit(const AuthUnauthenticated());
  }

  bool _refreshingProfile = false;

  /// Re-reads the profile from the server. Called when the app
  /// resumes and around notifications, so an account the admin
  /// just activated unlocks without signing in again. A failed
  /// refresh keeps the current state (offline must not lock or
  /// unlock anyone by itself).
  Future<void> refreshProfile() async {
    if (state is! AuthAuthenticated || _refreshingProfile) return;
    _refreshingProfile = true;
    try {
      final result = await _refreshProfile(const NoParams());
      final user = result.valueOrNull;
      if (user != null) {
        SessionGuard.reset();
        emit(AuthAuthenticated(user));
      } else if (SessionGuard.isLatched) {
        emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
      }
    } catch (_) {
      // Keep the current session state.
    } finally {
      _refreshingProfile = false;
    }
  }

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
}
