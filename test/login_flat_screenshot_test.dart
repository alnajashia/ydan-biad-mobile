// Approval screenshot (Ahmed, 2026-12-31): login flat, no card.
// Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/login_flat_screenshot_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_spacing.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/auth_card.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/build_input.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/form_button.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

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
  if (!_enabled) {
    test('screenshots opt-in', () {}, skip: 'pass SCREENSHOTS=true');
    return;
  }
  setUpAll(_loadFonts);

  testWidgets('login flat no card', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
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
        home: AuthCard(
          title: 'تسجيل الدخول',
          children: [
            BuildInput(
              label: 'رقم الهاتف',
              controller: TextEditingController(),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AppSpacing.md),
            BuildInput(
              label: 'كلمة المرور',
              controller: TextEditingController(),
              isPassword: true,
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () {},
                child: const Text('نسيت كلمة المرور؟'),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            FormButton(buttonName: 'تسجيل الدخول', functionName: () {}),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('ليس لديك حساب؟'),
                TextButton(onPressed: () {}, child: const Text('إنشاء حساب')),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.runAsync(() async {
      final context = tester.element(find.byType(AuthCard));
      await precacheImage(
        const AssetImage('assets/images/logo_ydan_biad.png'),
        context,
      );
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(AuthCard),
      matchesGoldenFile(
        '../../../login-flat-screenshots/1-تسجيل-الدخول-بدون-كارد.png',
      ),
    );
  });
}
