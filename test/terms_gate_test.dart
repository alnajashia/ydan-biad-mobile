// Terms gate (Ahmed, 2027-01-01): a signed-in customer whose
// `terms_accepted_at` is null — after login, or a saved
// session checked via GET /me on app start — meets the
// non-dismissible terms popup instead of the shell. Agreeing
// (button at the end of the scroll) POSTs /auth/terms/accept
// and enters; declining logs out and stays on login.
// Registration sends `terms: true` so a new account is
// created already accepted.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad/features/auth/data/models/user_model.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/accept_terms_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/terms_gate_popup.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeApiClient implements ApiClient {
  final List<(String, String, Object?)> calls = [];
  final Map<String, Object? Function(Object?)> handlers = {};

  Object? _call(String method, String path, Object? data) {
    calls.add((method, path, data));
    final fn = handlers['$method $path'];
    if (fn == null) throw UnimplementedError('$method $path');
    return fn(data);
  }

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
  }) async => _call('POST', path, data);

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => _call('GET', path, queryParameters);

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async => calls.add(('PUT_FILE', url, filePath));

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PUT', path, data);

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PATCH', path, data);

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => _call('DELETE', path, data);

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => _call('UPLOAD', path, fields);
}

class _FakeRepo implements AuthRepository, TermsRepository {
  AppUser? sessionUser;
  Failure? acceptFailure;
  int acceptCalls = 0;
  int logoutCalls = 0;

  static const notAccepted = AppUser(
    id: 1,
    fullName: 'أحمد',
    phone: '771234567',
  );
  static const accepted = AppUser(
    id: 1,
    fullName: 'أحمد',
    phone: '771234567',
    termsAcceptedAt: '2027-01-01T00:00:00Z',
  );

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => Success(sessionUser ?? notAccepted);

  @override
  Future<Result<AppUser>> acceptTerms() async {
    acceptCalls++;
    if (acceptFailure != null) return ResultFailure(acceptFailure!);
    sessionUser = accepted;
    return const Success(accepted);
  }

  @override
  Future<Result<void>> logout() async {
    logoutCalls++;
    sessionUser = null;
    return const Success(null);
  }

  @override
  Future<Result<AppUser?>> restoreSession() async => Success(sessionUser);

  @override
  Future<Result<AppUser?>> refreshCurrentUser() async => Success(sessionUser);

  @override
  Future<Result<AppUser>> register(RegistrationData data) async =>
      const Success(accepted);

  @override
  Future<Result<PhoneCodeSent>> sendPhoneCode(String phone) async =>
      const Success(PhoneCodeSent(retryAfterSeconds: 0, expiresInSeconds: 1));

  @override
  Future<Result<PhoneVerificationToken>> verifyPhoneCode({
    required String phone,
    required String code,
  }) async =>
      const Success(PhoneVerificationToken(token: 't', expiresInSeconds: 1));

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
}

AuthCubit _cubit(_FakeRepo repo) => AuthCubit(
  RestoreSessionUseCase(repo),
  LoginUseCase(repo),
  LogoutUseCase(repo),
  RefreshProfileUseCase(repo),
  acceptTerms: AcceptTermsUseCase(repo),
);

Widget _popup({
  required Future<String?> Function() onAgree,
  required Future<void> Function() onDecline,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light,
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: TermsGatePopup(onAgree: onAgree, onDeclineLogout: onDecline),
);

void main() {
  group('terms_accepted_at model', () {
    test('null means not accepted; a stamp means accepted', () {
      final without = UserModel.fromJson({
        'id': 1,
        'full_name': 'أحمد',
        'phone': '771234567',
        'terms_accepted_at': null,
      });
      expect(without.termsAcceptedAt, isNull);
      expect(without.hasAcceptedTerms, isFalse);

      final withStamp = UserModel.fromJson({
        'id': 1,
        'full_name': 'أحمد',
        'phone': '771234567',
        'terms_accepted_at': '2027-01-01T10:00:00Z',
      });
      expect(withStamp.hasAcceptedTerms, isTrue);
      // Cached-user round trip keeps the stamp.
      expect(
        UserModel.fromJson(UserModel.toJson(withStamp)).hasAcceptedTerms,
        isTrue,
      );
    });
  });

  group('remote terms endpoints', () {
    test('currentUser checks the session via GET /me', () async {
      final client = _FakeApiClient();
      client.handlers['GET /me'] = (_) => {
        'user': {
          'id': 1,
          'full_name': 'أحمد',
          'phone': '771234567',
          'terms_accepted_at': null,
        },
      };
      final user = await AuthRemoteDataSource(client).currentUser();
      expect(client.calls.single.$1, 'GET');
      expect(client.calls.single.$2, '/me');
      expect(user.hasAcceptedTerms, isFalse);
    });

    test('acceptTerms POSTs /auth/terms/accept and reads the user', () async {
      final client = _FakeApiClient();
      client.handlers['POST /auth/terms/accept'] = (_) => {
        'user': {
          'id': 1,
          'full_name': 'أحمد',
          'phone': '771234567',
          'terms_accepted_at': '2027-01-01T10:00:00Z',
        },
      };
      final (user, stamp) = await AuthRemoteDataSource(client).acceptTerms();
      expect(client.calls.single.$2, '/auth/terms/accept');
      expect(user?.hasAcceptedTerms, isTrue);
      expect(stamp, '2027-01-01T10:00:00Z');
    });

    test('registration sends terms: true', () async {
      final dir = await Directory.systemTemp.createTemp('terms_reg_');
      addTearDown(() => dir.delete(recursive: true));
      final front = File('${dir.path}/front.jpg')
        ..writeAsBytesSync(List.filled(10, 1));
      final back = File('${dir.path}/back.jpg')
        ..writeAsBytesSync(List.filled(10, 2));
      final client = _FakeApiClient();
      var presigns = 0;
      client.handlers['POST /uploads/presign-registration'] = (_) => {
        'direct_upload': true,
        'upload_url': 'https://example.invalid/up/${presigns++}',
        'path': 'identity/$presigns.jpg',
        'headers': <String, String>{},
      };
      Map<String, dynamic>? registerBody;
      client.handlers['POST /register'] = (data) {
        registerBody = Map<String, dynamic>.from(data as Map);
        return {
          'user': {
            'id': 2,
            'full_name': 'أحمد',
            'phone': '771234567',
            'terms_accepted_at': '2027-01-01T10:00:00Z',
          },
        };
      };
      final user = await AuthRemoteDataSource(client).register(
        RegistrationData(
          fullName: 'أحمد',
          phone: '771234567',
          password: 'secret123',
          phoneVerificationToken: 'tok',
          identityNumber: '123',
          identityFrontImagePath: front.path,
          identityBackImagePath: back.path,
        ),
      );
      expect(registerBody?['terms'], isTrue);
      expect(user.hasAcceptedTerms, isTrue);
    });
  });

  group('AuthCubit terms gate', () {
    test('login without acceptance must accept; agree enters', () async {
      final repo = _FakeRepo();
      final cubit = _cubit(repo);
      await cubit.login(phone: '771234567', password: 'secret123');
      expect(cubit.state, isA<AuthAuthenticated>());
      expect(cubit.mustAcceptTerms, isTrue);

      final error = await cubit.acceptTerms();
      expect(error, isNull);
      expect(repo.acceptCalls, 1);
      expect(cubit.mustAcceptTerms, isFalse);
      expect(cubit.currentUser?.hasAcceptedTerms, isTrue);
      await cubit.close();
    });

    test('saved session on app start must accept too', () async {
      final repo = _FakeRepo()..sessionUser = _FakeRepo.notAccepted;
      final cubit = _cubit(repo);
      await cubit.appStarted();
      expect(cubit.mustAcceptTerms, isTrue);
      await cubit.close();
    });

    test('failed accept keeps the gate and returns the error', () async {
      final repo = _FakeRepo()
        ..acceptFailure = const Failure('تعذر حفظ الموافقة، حاول مجدداً.');
      final cubit = _cubit(repo);
      await cubit.login(phone: '771234567', password: 'secret123');
      final error = await cubit.acceptTerms();
      expect(error, 'تعذر حفظ الموافقة، حاول مجدداً.');
      expect(cubit.mustAcceptTerms, isTrue);
      await cubit.close();
    });

    test('decline is logout, back to unauthenticated', () async {
      final repo = _FakeRepo();
      final cubit = _cubit(repo);
      await cubit.login(phone: '771234567', password: 'secret123');
      await cubit.logout();
      expect(repo.logoutCalls, 1);
      expect(cubit.state, isA<AuthUnauthenticated>());
      await cubit.close();
    });
  });

  group('TermsGatePopup', () {
    testWidgets('non-dismissible, agree at end, decline logs out', (
      tester,
    ) async {
      var agreed = 0;
      var declined = 0;
      await tester.pumpWidget(
        _popup(
          onAgree: () async {
            agreed++;
            return null;
          },
          onDecline: () async => declined++,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('terms-gate-popup')), findsOneWidget);
      expect(find.text('الشروط والأحكام'), findsWidgets);
      expect(
        find.text('يجب الموافقة على الشروط والأحكام لاستخدام التطبيق'),
        findsOneWidget,
      );
      // No close button anywhere.
      expect(find.byIcon(Icons.close), findsNothing);
      expect(find.byIcon(Icons.close_rounded), findsNothing);
      // Back is blocked.
      final popScope = tester.widget<PopScope>(find.byType(PopScope).first);
      expect(popScope.canPop, isFalse);
      // Agree sits at the end of the scroll: not built yet.
      expect(find.byKey(const ValueKey('terms-agree')), findsNothing);
      // Decline (logout) is the only other way out.
      expect(
        find.byKey(const ValueKey('terms-decline-logout')),
        findsOneWidget,
      );

      // Shortcut scrolls to the end, where agree appears.
      await tester.tap(find.byIcon(Icons.keyboard_double_arrow_down_rounded));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('terms-agree')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('terms-agree')));
      await tester.pumpAndSettle();
      expect(agreed, 1);
      expect(declined, 0);
    });

    testWidgets('decline tap calls logout; agree error stays in popup', (
      tester,
    ) async {
      var declined = 0;
      await tester.pumpWidget(
        _popup(
          onAgree: () async => 'تعذر حفظ الموافقة، حاول مجدداً.',
          onDecline: () async => declined++,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.keyboard_double_arrow_down_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('terms-agree')));
      await tester.pumpAndSettle();
      expect(find.text('تعذر حفظ الموافقة، حاول مجدداً.'), findsOneWidget);
      expect(find.byKey(const ValueKey('terms-gate-popup')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('terms-decline-logout')));
      await tester.pumpAndSettle();
      expect(declined, 1);
    });
  });
}
