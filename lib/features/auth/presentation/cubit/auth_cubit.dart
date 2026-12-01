import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
      emit(AuthAuthenticated(user));
      return;
    }
    // No session: a remembered guest choice reopens as guest.
    emit(const AuthUnauthenticated());
  }

  /// Used by the gate when a previous guest choice exists.
  Future<void> restoreGuest() async => emit(const AuthGuest());

  Future<void> login({required String phone, required String password}) async {
    emit(const AuthUnauthenticated(submitting: true));
    final result = await _login(LoginParams(phone: phone, password: password));
    result.fold(
      (failure) => emit(
        AuthUnauthenticated(
          error: failure.message,
          fieldErrors: failure.fieldErrors,
        ),
      ),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> enterGuest() async {
    await _enterGuest(const NoParams());
    emit(const AuthGuest());
  }

  Future<void> logout() async {
    await _logout(const NoParams());
    emit(const AuthUnauthenticated());
  }

  /// Leaves guest mode back to the login flow (from the account
  /// tab's «تسجيل الدخول» action).
  Future<void> exitGuestToLogin() async {
    await _exitGuest(const NoParams());
    emit(const AuthUnauthenticated());
  }
}
