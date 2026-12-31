// Approval screenshot (Ahmed, 2027-01-01): the
// non-dismissible terms popup after login — first as it
// opens, then scrolled to the end where the agree button
// sits. Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/terms_gate_screenshot_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/terms_gate_popup.dart';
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

  testWidgets('terms popup after login', (tester) async {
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
        home: TermsGatePopup(
          onAgree: () async => null,
          onDeclineLogout: () async {},
        ),
      ),
    );
    await tester.runAsync(() async {
      final context = tester.element(find.byType(TermsGatePopup));
      await precacheImage(
        const AssetImage('assets/images/logo_ydan_biad.png'),
        context,
      );
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TermsGatePopup),
      matchesGoldenFile(
        '../../terms-gate-screenshots/1-نافذة-الشروط-بعد-تسجيل-الدخول.png',
      ),
    );

    // End of the scroll: the agree button.
    await tester.tap(find.byIcon(Icons.keyboard_double_arrow_down_rounded));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TermsGatePopup),
      matchesGoldenFile(
        '../../terms-gate-screenshots/2-نافذة-الشروط-زر-الموافقة.png',
      ),
    );
  });
}
