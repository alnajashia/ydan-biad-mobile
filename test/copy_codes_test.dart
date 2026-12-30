import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/widgets/copyable_code_row.dart';
import 'package:ydan_biad/features/notifications/domain/entities/app_notification.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

void main() {
  test('notification codes extracted only from labelled رمز', () {
    const n = AppNotification(
      id: 1,
      title: 'تم إنشاء الشحنة #YB-DO6YAO',
      body: 'للمستلم احمد 771234567. رمز التحقق عند الاستلام: 123456',
      timeLabel: '',
    );
    expect(n.codes, hasLength(1));
    expect(n.codes.single.label, 'رمز التحقق عند الاستلام');
    expect(n.codes.single.code, '123456');
    const plain = AppNotification(
      id: 2,
      title: 'تم تفعيل حسابك',
      body: 'حسابك مفعّل الآن 123456',
      timeLabel: '',
    );
    expect(plain.codes, isEmpty);
  });

  testWidgets('copy icon copies only the code', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: CopyableCodeRow(
            label: 'رمز التحقق عند الاستلام',
            code: '123456',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.copy_outlined));
    await tester.pump();
    expect(copied, '123456');
    expect(find.text('تم نسخ الرمز'), findsOneWidget);
  });
}
