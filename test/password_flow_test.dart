import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ydan_biad/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

/// Records every POST so the payloads can be asserted 1:1 against
/// the backend contract.
class _RecordingApiClient implements ApiClient {
  final List<({String path, Object? data, bool public})> posts = [];

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async {
    posts.add((path: path, data: data, public: public));
    return {'message': 'تم بنجاح'};
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async => throw UnimplementedError('putFileToPresignedUrl');

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => null;
}

class _FakeAuthRepository implements AuthRepository {
  Failure? changeFailure;
  final List<String> calls = [];

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => const ResultFailure(ServerFailure('unused'));

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async {
    calls.add('forgot:$phone');
    return const Success('تم إرسال رمز التحقق إلى رقم هاتفك.');
  }

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async {
    calls.add('reset:$phone:$code:$password');
    return const Success(null);
  }

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    calls.add('change:$currentPassword:$password');
    if (changeFailure != null) return ResultFailure(changeFailure!);
    return const Success(null);
  }

  @override
  Future<Result<AppUser>> register(RegistrationData data) async =>
      const ResultFailure(ServerFailure('unused'));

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
  Future<Result<void>> logout() async => const Success(null);

  @override
  Future<Result<AppUser?>> refreshCurrentUser() async => const Success(null);

  @override
  Future<Result<AppUser?>> restoreSession() async => const Success(null);
}

Widget _host(Widget screen) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => screen)),
            child: const Text('افتح'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester, Widget screen) async {
  // The auth card is taller than the default 800x600 test surface;
  // use a phone-sized viewport so every button is tappable.
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_host(screen));
  await tester.tap(find.text('افتح'));
  await tester.pumpAndSettle();
}

void main() {
  group('AuthRemoteDataSource password endpoints', () {
    test(
      'forgot/reset are public, change is authenticated, payloads exact',
      () async {
        final client = _RecordingApiClient();
        final remote = AuthRemoteDataSource(client);

        final forgot = await remote.forgotPassword(phone: '+967 777 555 444');
        final reset = await remote.resetPassword(
          phone: '777555444',
          code: '123456',
          password: 'new-secret-1',
        );
        final change = await remote.changePassword(
          currentPassword: 'old-secret-1',
          password: 'new-secret-1',
        );

        expect(forgot, 'تم بنجاح');
        expect(reset, 'تم بنجاح');
        expect(change, 'تم بنجاح');
        expect(client.posts, hasLength(3));
        expect(client.posts[0].path, '/auth/forgot-password');
        expect(client.posts[0].public, isTrue);
        expect(client.posts[0].data, {'phone': '777555444'});
        expect(client.posts[1].path, '/auth/reset-password');
        expect(client.posts[1].public, isTrue);
        expect(client.posts[1].data, {
          'phone': '777555444',
          'code': '123456',
          'new_password': 'new-secret-1',
          'new_password_confirmation': 'new-secret-1',
        });
        expect(client.posts[2].path, '/me/password');
        expect(client.posts[2].public, isFalse);
        expect(client.posts[2].data, {
          'current_password': 'old-secret-1',
          'new_password': 'new-secret-1',
          'new_password_confirmation': 'new-secret-1',
        });
      },
    );
  });

  group('ForgotPasswordScreen', () {
    testWidgets('phone → SMS code + new password → back to login', (
      tester,
    ) async {
      final repo = _FakeAuthRepository();
      await _open(tester, ForgotPasswordScreen(repository: repo));

      expect(find.text('استعادة كلمة المرور'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '777555444');
      await tester.pump();
      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['forgot:777555444']);
      expect(find.text('رمز التحقق'), findsOneWidget);
      // Both password fields carry the eye toggle.
      expect(find.byIcon(Icons.visibility_off), findsNWidgets(2));

      // The code is six square boxes now: pasting the whole
      // code into the first box distributes it, and the two
      // password fields follow the boxes.
      await tester.enterText(find.byType(TextField).at(0), '123456');
      await tester.enterText(find.byType(TextField).at(6), 'new-secret-1');
      await tester.enterText(find.byType(TextField).at(7), 'different-1');
      await tester.pump();
      // Code complete → green «تم التحقق من الرمز»; the only
      // checklist rule is the backend minimum (8 characters).
      expect(find.text('تم التحقق من الرمز'), findsOneWidget);
      expect(find.text('8 أحرف على الأقل'), findsOneWidget);
      // Confirmation mismatch keeps Reset grey/disabled — the
      // tap cannot submit.
      final resetButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('تعيين كلمة المرور الجديدة'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(resetButton.onPressed, isNull);
      await tester.tap(find.text('تعيين كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(repo.calls, hasLength(1));

      await tester.enterText(find.byType(TextField).at(7), 'new-secret-1');
      await tester.pump();
      await tester.ensureVisible(find.text('تعيين كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تعيين كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'reset:777555444:123456:new-secret-1');
      expect(
        find.textContaining('سجّل الدخول الآن بكلمة المرور الجديدة'),
        findsOneWidget,
      );
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();
      expect(find.text('افتح'), findsOneWidget);
    });

    testWidgets('an invalid phone never reaches the backend', (tester) async {
      final repo = _FakeAuthRepository();
      await _open(tester, ForgotPasswordScreen(repository: repo));
      await tester.enterText(find.byType(TextField).first, '123');
      await tester.pump();
      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pumpAndSettle();
      expect(repo.calls, isEmpty);
      expect(find.text('رقم هاتف يمني غير صحيح'), findsOneWidget);
    });
  });

  group('ChangePasswordScreen', () {
    testWidgets('server field error shows, then success pops', (tester) async {
      final repo = _FakeAuthRepository()
        ..changeFailure = const ServerFailure(
          'كلمة المرور الحالية غير صحيحة',
          fieldErrors: {
            'current_password': ['كلمة المرور الحالية غير صحيحة'],
          },
        );
      await _open(tester, ChangePasswordScreen(repository: repo));

      expect(find.text('تغيير كلمة المرور'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsNWidgets(3));
      await tester.enterText(find.byType(TextField).at(0), 'wrong-pass-1');
      await tester.enterText(find.byType(TextField).at(1), 'new-secret-1');
      await tester.enterText(find.byType(TextField).at(2), 'new-secret-1');
      await tester.pump();
      await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(find.text('كلمة المرور الحالية غير صحيحة'), findsOneWidget);

      repo.changeFailure = null;
      await tester.enterText(find.byType(TextField).at(0), 'old-secret-1');
      await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'change:old-secret-1:new-secret-1');
      expect(find.text('تم تغيير كلمة المرور بنجاح.'), findsOneWidget);
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();
      expect(find.text('افتح'), findsOneWidget);
    });
  });
}
