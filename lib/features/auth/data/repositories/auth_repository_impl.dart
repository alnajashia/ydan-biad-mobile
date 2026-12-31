import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/network/session_guard.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/phone_verification.dart';
import '../../domain/entities/registration_data.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository, TermsRepository {
  const AuthRepositoryImpl(this._remote, this._local);

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async {
    try {
      final session = await _remote.login(phone: phone, password: password);
      await _local.saveSession(session);
      final user = _local.cachedUser;
      if (user == null) {
        return ResultFailure(ServerFailure(ErrorMessages.unexpected));
      }
      return Success(user);
    } catch (e) {
      return ResultFailure(mapLoginExceptionToFailure(e));
    }
  }

  @override
  Future<Result<AppUser>> register(RegistrationData data) async {
    try {
      final user = await _remote.register(data);
      // No session is created here: the account starts pending
      // activation and the flow signs in automatically, entering
      // the normal shell in its disabled pending state.
      return Success(user);
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<PhoneCodeSent>> sendPhoneCode(String phone) async {
    try {
      return Success(await _remote.sendPhoneCode(phone));
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<PhoneVerificationToken>> verifyPhoneCode({
    required String phone,
    required String code,
  }) async {
    try {
      return Success(await _remote.verifyPhoneCode(phone: phone, code: code));
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async {
    try {
      return Success(await _remote.forgotPassword(phone: phone));
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async {
    try {
      return Success(
        await _remote.resetPassword(
          phone: phone,
          code: code,
          password: password,
        ),
      );
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    try {
      return Success(
        await _remote.changePassword(
          currentPassword: currentPassword,
          password: password,
        ),
      );
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      if (await _local.hasSession) {
        try {
          await _remote.logout();
        } catch (_) {
          // Best effort: a dead network must not trap the user
          // in a session they asked to end.
        }
      }
    } finally {
      await _local.clearSession();
    }
    return const Success(null);
  }

  @override
  Future<Result<AppUser>> acceptTerms() async {
    try {
      final (user, stamp) = await _remote.acceptTerms();
      final accepted =
          user ??
          _local.cachedUser?.copyWith(
            termsAcceptedAt: stamp ?? DateTime.now().toUtc().toIso8601String(),
          );
      if (accepted == null) {
        return ResultFailure(ServerFailure(ErrorMessages.unexpected));
      }
      // The server confirmed (2xx): if its user payload somehow
      // still lacks the stamp, keep the local one so the popup
      // does not immediately return.
      final stamped = accepted.hasAcceptedTerms
          ? accepted
          : accepted.copyWith(
              termsAcceptedAt:
                  stamp ?? DateTime.now().toUtc().toIso8601String(),
            );
      await _local.saveUser(stamped);
      return Success(stamped);
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<AppUser?>> restoreSession() async {
    bool hasSession;
    try {
      hasSession = await _local.hasSession;
    } catch (_) {
      // Secure storage unavailable (e.g. keystore failure): treat
      // as signed out rather than trapping the app on a splash.
      hasSession = false;
    }
    if (!hasSession) return const Success(null);
    final cached = _local.cachedUser;
    try {
      final fresh = await _remote.currentUser();
      if (fresh.status == UserStatus.suspended) {
        await _local.clearSession();
        await SessionGuard.notifyAccountSuspended();
        return const Success(null);
      }
      await _local.saveUser(fresh);
      return Success(fresh);
    } catch (e) {
      // Suspended mid-restore: the interceptor already cleared
      // the session and showed «تم إيقاف حسابك» — never fall
      // back to the cached user and reopen the shell.
      if (SessionGuard.isLatched || _isSuspendedError(e)) {
        await _local.clearSession();
        await SessionGuard.notifyAccountSuspended();
        return const Success(null);
      }
      // Offline or expired beyond refresh: fall back to the
      // cached user so the app still opens into the shell; the
      // refresh interceptor handles token renewal on real calls.
      return Success(cached);
    }
  }

  @override
  Future<Result<AppUser?>> refreshCurrentUser() async {
    if (!await _local.hasSession) return const Success(null);
    try {
      final fresh = await _remote.currentUser();
      if (fresh.status == UserStatus.suspended) {
        await _local.clearSession();
        await SessionGuard.notifyAccountSuspended();
        return const Success(null);
      }
      await _local.saveUser(fresh);
      return Success(fresh);
    } catch (e) {
      if (SessionGuard.isLatched || _isSuspendedError(e)) {
        await _local.clearSession();
        await SessionGuard.notifyAccountSuspended();
        return const Success(null);
      }
      return ResultFailure(mapExceptionToFailure(e));
    }
  }
}

/// Whether a restore failure is the backend refusing a suspended
/// / not-active account (also covered by the interceptor latch).
bool _isSuspendedError(Object e) =>
    e is ServerException &&
    SessionGuard.isAccountSuspendedResponse(
      statusCode: e.statusCode,
      data: {
        'message': e.errorModel.message,
        'errors': e.errorModel.fieldErrors,
      },
    );
