import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/constants/app_enums.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/register_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/register_cubit.dart';

class FakeAuthRepository implements AuthRepository {
  AppUser? sessionUser;
  Failure? loginFailure;
  Failure? registerFailure;
  AppUser? refreshedUser;
  RegistrationData? lastRegistration;
  int loginCalls = 0;
  int registerCalls = 0;
  Duration delay = Duration.zero;

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async {
    loginCalls++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (loginFailure != null) return ResultFailure(loginFailure!);
    sessionUser = const AppUser(id: 1, fullName: 'أحمد', phone: '771234567');
    return Success(sessionUser!);
  }

  @override
  Future<Result<AppUser>> register(RegistrationData data) async {
    registerCalls++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    lastRegistration = data;
    if (registerFailure != null) return ResultFailure(registerFailure!);
    return const Success(AppUser(id: 2, fullName: 'جديد', phone: '770000000'));
  }

  @override
  Future<Result<PhoneCodeSent>> sendPhoneCode(String phone) async =>
      const Success(PhoneCodeSent(retryAfterSeconds: 0, expiresInSeconds: 900));

  @override
  Future<Result<PhoneVerificationToken>> verifyPhoneCode({
    required String phone,
    required String code,
  }) async => const Success(
    PhoneVerificationToken(token: 'test-token', expiresInSeconds: 1800),
  );

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async =>
      const Success(null);

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<void>> logout() async {
    sessionUser = null;
    return const Success(null);
  }

  @override
  Future<Result<AppUser?>> restoreSession() async {
    return Success(sessionUser);
  }

  @override
  Future<Result<AppUser?>> refreshCurrentUser() async =>
      Success(refreshedUser ?? sessionUser);
}

AuthCubit makeAuthCubit(FakeAuthRepository repo) => AuthCubit(
  RestoreSessionUseCase(repo),
  LoginUseCase(repo),
  LogoutUseCase(repo),
  RefreshProfileUseCase(repo),
);

void main() {
  group('AuthCubit', () {
    test('appStarted without a session lands on unauthenticated', () async {
      final cubit = makeAuthCubit(FakeAuthRepository());
      await cubit.appStarted();
      expect(cubit.state, isA<AuthUnauthenticated>());
      await cubit.close();
    });

    test('appStarted restores a saved session', () async {
      final repo = FakeAuthRepository()
        ..sessionUser = const AppUser(id: 7, fullName: 'سارة', phone: '7');
      final cubit = makeAuthCubit(repo);
      await cubit.appStarted();
      final state = cubit.state;
      expect(state, isA<AuthAuthenticated>());
      expect((state as AuthAuthenticated).user.fullName, 'سارة');
      await cubit.close();
    });

    test('login success authenticates; failure keeps field errors', () async {
      final repo = FakeAuthRepository();
      final cubit = makeAuthCubit(repo);
      await cubit.login(phone: '771234567', password: 'secret123');
      expect(cubit.state, isA<AuthAuthenticated>());

      repo.loginFailure = const Failure(
        'invalid',
        fieldErrors: {
          'phone': ['رقم الهاتف غير مسجل'],
        },
      );
      await cubit.login(phone: '771234567', password: 'wrong');
      final state = cubit.state;
      expect(state, isA<AuthUnauthenticated>());
      expect(
        (state as AuthUnauthenticated).errorFor('phone'),
        'رقم الهاتف غير مسجل',
      );
      await cubit.close();
    });

    test('a second login while submitting does not call again', () async {
      final repo = FakeAuthRepository()
        ..delay = const Duration(milliseconds: 50);
      final cubit = makeAuthCubit(repo);
      final first = cubit.login(phone: '771234567', password: 'secret123');
      await cubit.login(phone: '771234567', password: 'secret123');
      await first;
      expect(repo.loginCalls, 1);
      expect(cubit.state, isA<AuthAuthenticated>());
      await cubit.close();
    });

    test('pending activation unlocks when refresh shows active', () async {
      final repo = FakeAuthRepository()
        ..sessionUser = const AppUser(
          id: 3,
          fullName: 'قيد التفعيل',
          phone: '771234567',
          status: UserStatus.inactive,
        );
      final cubit = makeAuthCubit(repo);
      await cubit.appStarted();
      expect(cubit.isPendingActivation, isTrue);
      repo.refreshedUser = const AppUser(
        id: 3,
        fullName: 'قيد التفعيل',
        phone: '771234567',
        status: UserStatus.active,
        accountVerifiedAt: '2026-12-28T00:00:00Z',
      );
      await cubit.refreshProfile();
      expect(cubit.isPendingActivation, isFalse);
      expect(cubit.currentUser?.isActivated, isTrue);
      await cubit.close();
    });

    test('logout returns to unauthenticated', () async {
      final repo = FakeAuthRepository();
      final cubit = makeAuthCubit(repo);
      await cubit.login(phone: '771234567', password: 'secret123');
      await cubit.logout();
      expect(cubit.state, isA<AuthUnauthenticated>());
      await cubit.close();
    });
  });

  group('RegisterCubit', () {
    test('submit sends the accumulated data and succeeds', () async {
      final repo = FakeAuthRepository();
      final cubit = RegisterCubit(RegisterUseCase(repo));
      cubit.update(
        cubit.state.data.copyWith(fullName: 'محمد', phone: '771234567'),
      );
      await cubit.submit();
      expect(cubit.state.submission, RegisterSubmission.success);
      expect(cubit.state.createdUser?.id, 2);
      expect(repo.lastRegistration?.fullName, 'محمد');
      await cubit.close();
    });

    test('a second submit while submitting does not call again', () async {
      final repo = FakeAuthRepository()
        ..delay = const Duration(milliseconds: 50);
      final cubit = RegisterCubit(RegisterUseCase(repo));
      final first = cubit.submit();
      await cubit.submit();
      await first;
      expect(repo.registerCalls, 1);
      expect(cubit.state.submission, RegisterSubmission.success);
      await cubit.close();
    });

    test('submit failure exposes the server field errors', () async {
      final repo = FakeAuthRepository()
        ..registerFailure = const Failure(
          'invalid',
          fieldErrors: {
            'identity_number': ['رقم الهوية مستخدم'],
          },
        );
      final cubit = RegisterCubit(RegisterUseCase(repo));
      await cubit.submit();
      expect(cubit.state.submission, RegisterSubmission.failure);
      expect(cubit.state.fieldErrors['identity_number'], ['رقم الهوية مستخدم']);
      await cubit.close();
    });
  });
}
