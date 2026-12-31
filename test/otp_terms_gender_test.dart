import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/constants/app_enums.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/core/widgets/otp_code_field.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/register_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/send_phone_code_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/verify_phone_code_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/phone_verification_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/register_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ydan_biad/features/auth/presentation/screens/register/customer_register.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/gender_selector.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => const ResultFailure(ServerFailure('unused'));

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

Widget _host(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: ThemeData(brightness: brightness),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

void _phoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _box(int i) => find.byKey(ValueKey('otp-box-$i'));

bool _boxHasFocus(WidgetTester tester, int i) =>
    tester.widget<TextField>(_box(i)).focusNode!.hasFocus;

String _boxText(WidgetTester tester, int i) =>
    tester.widget<TextField>(_box(i)).controller!.text;

void main() {
  group('OtpCodeField', () {
    testWidgets('six square boxes, typing auto-advances', (tester) async {
      _phoneSurface(tester);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(OtpCodeField(controller: controller, autofocus: true)),
      );
      await tester.pump();

      expect(find.byType(TextField), findsNWidgets(6));
      final size = tester.getSize(_box(0));
      expect(size.width, size.height);

      await tester.enterText(_box(0), '1');
      await tester.pump();
      expect(controller.text, '1');
      expect(_boxHasFocus(tester, 1), isTrue);

      await tester.enterText(_box(1), '2');
      await tester.pump();
      expect(controller.text, '12');
      expect(_boxHasFocus(tester, 2), isTrue);
    });

    testWidgets('pasting the full code distributes it across boxes', (
      tester,
    ) async {
      _phoneSurface(tester);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? completed;
      await tester.pumpWidget(
        _host(
          OtpCodeField(
            controller: controller,
            onCompleted: (code) => completed = code,
          ),
        ),
      );
      await tester.pump();

      await tester.enterText(_box(0), '482910');
      await tester.pump();

      expect(controller.text, '482910');
      for (var i = 0; i < 6; i++) {
        expect(_boxText(tester, i), '482910'[i]);
      }
      expect(completed, '482910');
    });

    testWidgets('backspace on an empty box clears and focuses previous', (
      tester,
    ) async {
      _phoneSurface(tester);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_host(OtpCodeField(controller: controller)));
      await tester.pump();

      await tester.enterText(_box(0), '123');
      await tester.pump();
      expect(controller.text, '123');
      expect(_boxHasFocus(tester, 3), isTrue);

      // Box 4 is empty: backspace steps back and clears the 3.
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.text, '12');
      expect(_boxHasFocus(tester, 2), isTrue);
    });

    testWidgets('renders in dark theme with an error', (tester) async {
      _phoneSurface(tester);
      final controller = TextEditingController(text: '12');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          OtpCodeField(controller: controller, errorText: 'رمز غير صحيح'),
          brightness: Brightness.dark,
        ),
      );
      await tester.pump();
      expect(find.text('رمز غير صحيح'), findsOneWidget);
      expect(_boxText(tester, 0), '1');
      expect(_boxText(tester, 1), '2');
    });
  });

  group('GenderSelector', () {
    testWidgets('none selected by default, tap selects a card', (tester) async {
      _phoneSurface(tester);
      Gender? selected;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) => GenderSelector(
              value: selected,
              onChanged: (gender) => setState(() => selected = gender),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('ذكر'), findsOneWidget);
      expect(find.text('أنثى'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsNothing);

      await tester.tap(find.text('أنثى'));
      await tester.pump();
      expect(selected, Gender.female);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      // Female selected shows the women-team verification note.
      expect(find.text('يتوفر فريق نسائي للتحقق'), findsOneWidget);

      await tester.tap(find.text('ذكر'));
      await tester.pump();
      expect(selected, Gender.male);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
    });
  });

  group('Register terms + gender', () {
    Future<void> pumpRegister(WidgetTester tester) async {
      _phoneSurface(tester);
      final repo = _FakeAuthRepository();
      await tester.pumpWidget(
        _host(
          MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => RegisterCubit(RegisterUseCase(repo))),
              BlocProvider(
                create: (_) => PhoneVerificationCubit(
                  SendPhoneCodeUseCase(repo),
                  VerifyPhoneCodeUseCase(repo),
                ),
              ),
            ],
            child: const RegisterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Checkbox termsCheckbox(WidgetTester tester) =>
        tester.widget<Checkbox>(find.byType(Checkbox));

    testWidgets('agreeing in the terms screen checks the box', (tester) async {
      await pumpRegister(tester);
      expect(termsCheckbox(tester).value, isFalse);
      // Gender starts unselected.
      expect(find.byIcon(Icons.check_rounded), findsNothing);

      await tester.ensureVisible(
        find.textContaining('الشروط والأحكام', findRichText: true),
      );
      await tester.tap(
        find.textContaining('الشروط والأحكام', findRichText: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('الشروط والأحكام'), findsWidgets);
      expect(find.text('اقرأ الشروط بهدوء ووافق عليها'), findsOneWidget);
      // The agree button appears only at the end of the terms
      // (Ahmed, 2026-12-31); the shortcut scrolls there.
      expect(find.text('أوافق على الشروط والأحكام'), findsNothing);
      expect(
        find.byIcon(Icons.keyboard_double_arrow_down_rounded),
        findsOneWidget,
      );
      await tester.tap(
        find.byIcon(Icons.keyboard_double_arrow_down_rounded),
      );
      await tester.pumpAndSettle();
      expect(find.text('أوافق على الشروط والأحكام'), findsOneWidget);

      await tester.tap(find.text('أوافق على الشروط والأحكام'));
      await tester.pumpAndSettle();

      expect(termsCheckbox(tester).value, isTrue);
    });

    testWidgets('back from terms without agreeing leaves box unchecked', (
      tester,
    ) async {
      await pumpRegister(tester);

      await tester.ensureVisible(
        find.textContaining('الشروط والأحكام', findRichText: true),
      );
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('الشروط والأحكام'), findsWidgets);
      expect(find.text('اقرأ الشروط بهدوء ووافق عليها'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(termsCheckbox(tester).value, isFalse);
    });

    testWidgets('scroll-to-bottom button reaches the last section', (
      tester,
    ) async {
      await pumpRegister(tester);
      await tester.ensureVisible(
        find.textContaining('الشروط والأحكام', findRichText: true),
      );
      await tester.tap(
        find.textContaining('الشروط والأحكام', findRichText: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('التواصل والشكاوى'), findsNothing);
      await tester.tap(find.byIcon(Icons.keyboard_double_arrow_down_rounded));
      await tester.pumpAndSettle();
      expect(find.text('التواصل والشكاوى'), findsOneWidget);
    });
  });

  group('Reset password checklist', () {
    testWidgets(
      'only the 8-character rule; reset grey until valid, then orange',
      (tester) async {
        _phoneSurface(tester);
        await tester.pumpWidget(
          _host(
            ForgotPasswordScreen(
              initialPhone: '777555444',
              repository: _FakeAuthRepository(),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('إرسال رمز التحقق'));
        // Bounded pumps, not pumpAndSettle: the autofocused OTP
        // box's blinking cursor schedules frames forever, so
        // pumpAndSettle never settles on this screen.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        ElevatedButton resetButton() => tester.widget<ElevatedButton>(
          find.ancestor(
            of: find.text('تعيين كلمة المرور'),
            matching: find.byType(ElevatedButton),
          ),
        );

        // No code yet: no verified line, reset grey, cancel present.
        expect(find.text('تم التحقق من الرمز'), findsNothing);
        expect(find.text('إلغاء'), findsOneWidget);
        expect(resetButton().onPressed, isNull);
        // Checklist has ONLY the minimum-length rule — no
        // uppercase/lowercase/number items.
        expect(find.text('8 أحرف على الأقل'), findsOneWidget);
        expect(find.textContaining('حرف كبير'), findsNothing);
        expect(find.textContaining('حرف صغير'), findsNothing);
        expect(find.textContaining('رقم واحد'), findsNothing);
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);

        await tester.enterText(find.byType(TextField).at(0), '123456');
        await tester.pump();
        expect(find.text('تم التحقق من الرمز'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

        // Short password: checklist still unmet, reset grey.
        await tester.enterText(find.byType(TextField).at(6), 'abc');
        await tester.enterText(find.byType(TextField).at(7), 'abc');
        await tester.pump();
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);
        expect(resetButton().onPressed, isNull);

        // A plain 8-letter lowercase password is valid — no
        // forced strong-password rules.
        await tester.enterText(find.byType(TextField).at(6), 'abcdefgh');
        await tester.enterText(find.byType(TextField).at(7), 'abcdefgh');
        await tester.pump();
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        expect(resetButton().onPressed, isNotNull);
      },
    );
  });
}
