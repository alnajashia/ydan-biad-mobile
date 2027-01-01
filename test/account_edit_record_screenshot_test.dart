// Approval screenshot (Ahmed, 2026-12-31): «حالة طلب التعديل»
// card opens the request record — status, date, each field
// old → new (ذكر ← أنثى). Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/account_edit_record_screenshot_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/profile/presentation/screens/account_edit_record_screen.dart';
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
  test('record parses backend changes old to new', () {
    final request = AccountEditRequest.fromJson({
      'id': 7,
      'status': 'pending',
      'created_at': '2026-12-31T20:00:00+03:00',
      'changes': [
        {
          'field': 'gender',
          'label_ar': 'الجنس',
          'old': 'male',
          'new': 'female',
        },
        {
          'field': 'full_name',
          'label_ar': 'الاسم الكامل',
          'old': 'محمد أحمد قاسم علي',
          'new': 'محمد أحمد قاسم',
        },
      ],
    });
    expect(request.changes, hasLength(2));
    expect(request.changes.first.oldValue, 'male');
    expect(request.changes.first.newValue, 'female');
    expect(request.createdAt, isNotNull);
  });

  if (!_enabled) return;
  setUpAll(_loadFonts);

  testWidgets('account edit record', (tester) async {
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
        home: AccountEditRecordScreen(
          user: const AppUser(
            id: 1,
            fullName: 'محمد أحمد قاسم علي',
            phone: '781623287',
          ),
          request: AccountEditRequest(
            id: 7,
            status: 'pending',
            createdAt: DateTime(2026, 12, 31),
            changes: const [
              AccountEditChange(
                field: 'full_name',
                labelAr: 'الاسم الكامل',
                oldValue: 'محمد أحمد قاسم علي',
                newValue: 'محمد أحمد قاسم',
              ),
              AccountEditChange(
                field: 'gender',
                labelAr: 'الجنس',
                oldValue: 'male',
                newValue: 'female',
              ),
              AccountEditChange(
                field: 'identity_expiry_date',
                labelAr: 'تاريخ انتهاء الهوية',
                oldValue: '2027-12-20',
                newValue: '2030-01-15',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ذكر'), findsOneWidget);
    expect(find.text('أنثى'), findsOneWidget);
    await expectLater(
      find.byType(AccountEditRecordScreen),
      matchesGoldenFile('goldens/account_edit_record.png'),
    );
  });
}
