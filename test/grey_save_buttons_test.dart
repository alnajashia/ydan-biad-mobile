import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ydan_biad/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => const ResultFailure(ServerFailure('unused'));

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async =>
      const Success('sent');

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
  Future<Result<void>> enterGuestMode() async => const Success(null);

  @override
  Future<bool> get isGuest async => false;

  @override
  Future<Result<void>> exitGuestMode() async => const Success(null);

  @override
  Future<Result<AppUser?>> restoreSession() async => const Success(null);
}

Widget _host(Widget screen) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: screen,
  );
}

ElevatedButton _buttonWith(WidgetTester tester, String label) {
  return tester.widget<ElevatedButton>(
    find.ancestor(of: find.text(label), matching: find.byType(ElevatedButton)),
  );
}

void main() {
  test('disabled primary button is flat grey, not faded orange', () {
    final style = AppTheme.light.elevatedButtonTheme.style!;
    final bg = style.backgroundColor!.resolve({WidgetState.disabled});
    expect(bg, const Color(0xFFD8DADE));
    final darkBg = AppTheme.dark.elevatedButtonTheme.style!.backgroundColor!
        .resolve({WidgetState.disabled});
    expect(darkBg, const Color(0xFF35363B));
  });

  testWidgets('change password: grey until every field is filled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _host(ChangePasswordScreen(repository: _FakeAuthRepository())),
    );
    await tester.pumpAndSettle();

    expect(_buttonWith(tester, 'حفظ كلمة المرور الجديدة').onPressed, isNull);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'old-secret-1');
    await tester.enterText(fields.at(1), 'new-secret-1');
    await tester.pump();
    expect(_buttonWith(tester, 'حفظ كلمة المرور الجديدة').onPressed, isNull);

    await tester.enterText(fields.at(2), 'new-secret-1');
    await tester.pump();
    expect(_buttonWith(tester, 'حفظ كلمة المرور الجديدة').onPressed, isNotNull);
  });

  testWidgets('forgot password: grey until the phone is filled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _host(ForgotPasswordScreen(repository: _FakeAuthRepository())),
    );
    await tester.pumpAndSettle();

    expect(_buttonWith(tester, 'إرسال رمز التحقق').onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, '777555444');
    await tester.pump();
    expect(_buttonWith(tester, 'إرسال رمز التحقق').onPressed, isNotNull);
  });
}
