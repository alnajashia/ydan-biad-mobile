// Phone-error visibility on the customer auth screens
// (2026-12-31): the courier/driver login hid its phone error
// because _login returned before validate() on a field with no
// autovalidate. The customer screens pass errorText directly
// with setState instead — these tests prove the exact-cause
// message actually appears for an incomplete number, and that
// no login request is attempted.
//
// Approval screenshot (opt-in, like the other screenshot tests):
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/login_phone_error_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/app_validators.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ydan_biad/features/auth/presentation/screens/login_screen.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/form_button.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _screenshots = bool.fromEnvironment('SCREENSHOTS');
const _incompletePhone = '77783838'; // 8 digits
const _phoneError = 'رقم الهاتف ناقص، يجب أن يكون 9 أرقام';

class _FakeAuthRepository implements AuthRepository {
  int loginCalls = 0;
  int forgotCalls = 0;

  @override
  Future<Result<AppUser?>> restoreSession() async =>
      const Success<AppUser?>(null);

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async {
    loginCalls++;
    throw StateError('login must not be attempted with a bad phone');
  }

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async {
    forgotCalls++;
    throw StateError('forgot-password must not be attempted');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _loadFonts() async {
  final almarai = FontLoader('Almarai');
  for (final name in [
    'Almarai-Regular',
    'Almarai-Light',
    'Almarai-Bold',
    'Almarai-ExtraBold',
  ]) {
    almarai.addFont(rootBundle.load('assets/fonts/$name.ttf'));
  }
  await almarai.load();
  final icons = File(
    '${Platform.environment['HOME']}/workspace/toolchain/flutter/bin/cache/'
    'artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(await icons.readAsBytes())));
    await loader.load();
  }
}

void main() {
  if (_screenshots) setUpAll(_loadFonts);
  setUp(() {
    AppValidators.locale = 'ar';
    SharedPreferences.setMockInitialValues({});
  });

  Future<_FakeAuthRepository> pumpLogin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await sl.reset();
    addTearDown(() async => sl.reset());
    final repo = _FakeAuthRepository();
    final auth = AuthCubit(
      RestoreSessionUseCase(repo),
      LoginUseCase(repo),
      LogoutUseCase(repo),
      RefreshProfileUseCase(repo),
    );
    addTearDown(auth.close);
    await auth.appStarted();
    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: auth,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const LoginScreen(),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return repo;
  }

  Future<void> enterIncompletePhoneAndTapLogin(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, _incompletePhone);
    await tester.enterText(find.byType(TextField).last, '12345678');
    await tester.pump();
    expect(find.text(_phoneError), findsNothing);
    await tester.ensureVisible(find.byType(FormButton));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byType(FormButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets(
    'login: incomplete phone shows the exact-cause error, no request',
    (tester) async {
      final repo = await pumpLogin(tester);
      await enterIncompletePhoneAndTapLogin(tester);
      expect(find.text(_phoneError), findsOneWidget);
      expect(repo.loginCalls, 0);
    },
  );

  testWidgets(
    'forgot password: incomplete phone shows the same error, no request',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1950);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final repo = _FakeAuthRepository();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: ForgotPasswordScreen(
            initialPhone: _incompletePhone,
            repository: repo,
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(_phoneError), findsNothing);
      await tester.tap(find.byType(FormButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(_phoneError), findsOneWidget);
      expect(repo.forgotCalls, 0);
    },
  );

  testWidgets('23 login phone error screenshot', (tester) async {
    await pumpLogin(tester);
    final ctx = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      try {
        await precacheImage(
          const AssetImage('assets/images/logo_ydan_biad.png'),
          ctx,
        );
      } catch (_) {}
    });
    await tester.pump(const Duration(milliseconds: 200));
    await enterIncompletePhoneAndTapLogin(tester);
    expect(find.text(_phoneError), findsOneWidget);
    // Dismiss the keyboard focus ring for a clean shot.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots/23_login_phone_error.png'),
    );
  }, skip: !_screenshots);
}
