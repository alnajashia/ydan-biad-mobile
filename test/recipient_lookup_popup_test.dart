// Recipient lookup popups (Ahmed, 2026-12-30): tapping outside
// the autofill popup stays on the lookup screen; a not-found
// search stays on the lookup screen with the «الرقم غير مسجل»
// banner — no popup, no silent advance.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/shipment_wizard_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeApiClient implements ApiClient {
  bool recipientFound = true;

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    if (path.contains('recipients/search')) {
      if (!recipientFound) throw NotFoundException(const ErrorModel(statusCode: 404, message: 'Not found'));
      return {
        'recipient': {
          'name': 'حمزة محمد',
          'phone': '774871117',
          'city': 'أمانة العاصمة',
          'district': 'بني الحارث',
        },
      };
    }
    if (path.contains('profile')) return {'customer': <String, dynamic>{}};
    return {'data': <dynamic>[]};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApiClient client;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    client = _FakeApiClient();
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));
  });
  tearDown(() async => sl.reset());

  Future<void> pumpWizard(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
        home: ShipmentWizardScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '774871117');
    await tester.tap(find.text('بحث'));
    await tester.pumpAndSettle();
  }

  testWidgets('outside tap on autofill popup stays on lookup', (tester) async {
    await pumpWizard(tester);
    expect(find.text('هل تريد تعبئة بيانات المستلم تلقائياً؟'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('رقم المستلم'), findsOneWidget);
    expect(find.text('الاسم الكامل'), findsNothing);
  });

  testWidgets('not found stays with banner, no popup', (tester) async {
    client.recipientFound = false;
    await pumpWizard(tester);
    expect(find.text('الرقم غير مسجل'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('رقم المستلم'), findsOneWidget);
    expect(find.text('الاسم الكامل'), findsNothing);
  });
}
