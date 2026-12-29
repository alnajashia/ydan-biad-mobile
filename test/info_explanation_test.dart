import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/errors/error_messages.dart';
import 'package:ydan_biad/core/widgets/info_explanation.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

void main() {
  testWidgets('explanation hidden until the left info icon is tapped', (
    tester,
  ) async {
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
          body: TitleWithInfoExplanation(
            title: 'سعر التوصيل داخل المدينة',
            infoBody: 'شرح مفصل لا يظهر تحت العنوان',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('شرح مفصل لا يظهر تحت العنوان'), findsNothing);
    // Icon sits on the physical left of the title (RTL included).
    expect(
      tester.getCenter(find.byIcon(Icons.info_outline)).dx,
      lessThan(tester.getCenter(find.text('سعر التوصيل داخل المدينة')).dx),
    );

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.text('شرح مفصل لا يظهر تحت العنوان'), findsOneWidget);
  });

  test('plain wording drops internal mentions, keeps meaning', () {
    expect(
      ErrorMessages.plainWording(
        'إذا لم يوجد سعر لها في جدول الأسعار تُحذف من قاعدة البيانات '
        'عند انقطاع الاتصال بالخادم',
      ),
      'إذا لم يوجد سعر لها في أسعار النقل بين الفرعين تُحذف '
      'عند انقطاع الاتصال بالخدمة',
    );
    expect(
      ErrorMessages.plainWording(
        'Deleted from the database; no price table on the server',
      ),
      'Deleted ; no transfer prices between branches on the service',
    );
  });

  test('no internal wording in customer strings (arb)', () {
    for (final path in ['lib/l10n/app_ar.arb', 'lib/l10n/app_en.arb']) {
      final text = File(path).readAsStringSync();
      for (final banned in [
        'جدول الأسعار',
        'قاعدة البيانات',
        'الخادم',
        'price table',
        'database',
        'server',
        'backend',
      ]) {
        expect(text.contains(banned), isFalse, reason: '$path: $banned');
      }
    }
  });
}
