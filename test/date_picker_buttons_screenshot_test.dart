// Approval screenshot (Ahmed, 2026-12-31): date-picker OK/Cancel
// raised slightly from the dialog's bottom edge.
// Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/date_picker_buttons_screenshot_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/widgets/app_date_picker.dart';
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

  testWidgets('22 date picker buttons raised', (tester) async {
    tester.view.physicalSize = const Size(900, 1950);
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
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppDatePicker(
                  context: context,
                  initialDate: DateTime(2027, 12, 31),
                  firstDate: DateTime(2026),
                  lastDate: DateTime(2035),
                  helpText: 'تاريخ الانتهاء',
                ),
                child: const Text('تاريخ الانتهاء'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('تاريخ الانتهاء'));
    await tester.pumpAndSettle();

    // OK/Cancel sit clear of the dialog's bottom edge.
    final dialogBottom =
        tester.getBottomLeft(find.byType(DatePickerDialog)).dy;
    final buttons = find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextButton),
    );
    expect(buttons, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      final textBottom = tester
          .getBottomLeft(
            find.descendant(of: buttons.at(i), matching: find.byType(Text)),
          )
          .dy;
      expect(
        dialogBottom - textBottom,
        greaterThanOrEqualTo(20),
        reason: 'button $i too close to the dialog bottom edge',
      );
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots/22_date_picker_buttons.png'),
    );
  });
}
