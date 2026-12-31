import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/prices_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function()> handlers = {};

  void on(String path, Object? Function() fn) => handlers[path] = fn;

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    final fn = handlers[path];
    if (fn == null) throw UnimplementedError(path);
    return fn();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeApiClient client;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    client = _FakeApiClient();
    client.on('/customer/profile', () {
      return {
        'customer': {'city_id': 1, 'district_id': 10},
      };
    });
    client.on('/customer/addresses', () {
      return {
        'data': {
          'id': 1,
          'city_id': 1,
          'district_id': 10,
          'address_line': 'حي',
        },
      };
    });
    client.on('/customer/reference/cities', () {
      return {
        'data': [
          {
            'id': 1,
            'name_ar': 'أمانة العاصمة',
            'delivery_price': '1000.00',
            'districts': [
              {
                'id': 10,
                'city_id': 1,
                'name_ar': 'بني الحارث',
                'delivery_price': 1200,
              },
              {'id': 11, 'city_id': 1, 'name_ar': 'شعوب'},
            ],
          },
          {
            'id': 2,
            'name_ar': 'تعز',
            'districts': [
              {'id': 20, 'city_id': 2, 'name_ar': 'القاهرة'},
            ],
          },
        ],
      };
    });
    client.on('/customer/reference/prices', () {
      return {
        'data': [
          {
            'source_city_id': 1,
            'destination_city_id': 2,
            'source_city': {'name_ar': 'أمانة العاصمة'},
            'destination_city': {'name_ar': 'تعز'},
            'price_per_kg': 500,
          },
        ],
      };
    });
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));
  });

  test('cities parse city and district delivery prices', () async {
    final api = CustomerApiService(client);
    final cities = await api.getCities();
    expect(cities.first.deliveryPrice, 1000);
    expect(cities.first.districts.first.deliveryPrice, 1200);
    expect(cities.first.districts.last.deliveryPrice, isNull);
    expect(cities.last.deliveryPrice, isNull);
    // Round-trip through the on-device cache shape keeps the fees.
    final roundTripped = ReferenceCity.fromJson(cities.first.toJson());
    expect(roundTripped.deliveryPrice, 1000);
    expect(roundTripped.districts.first.deliveryPrice, 1200);
  });

  testWidgets('prices page shows intra-city fee, own district first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 1.0;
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
        home: PricesScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('سعر التوصيل داخل المدينة'), findsOneWidget);
    // Explanation is NOT visible under the title; it opens from
    // the info icon on the left of the title.
    expect(
      find.textContaining('يأتي الموصل إليك ويستلم الشحنة من منزلك'),
      findsNothing,
    );
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    expect(
      tester.getCenter(find.byIcon(Icons.info_outline)).dx,
      lessThan(tester.getCenter(find.text('سعر التوصيل داخل المدينة')).dx),
    );
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('يأتي الموصل إليك ويستلم الشحنة من منزلك'),
      findsOneWidget,
    );
    expect(find.textContaining('جدول الأسعار'), findsNothing);
    await tester.tap(find.text('حسناً'));
    await tester.pumpAndSettle();
    // No separate «مدينتك» card (Ahmed, 2026-12-31); his city
    // stays first/highlighted in the list, district fee wins.
    expect(find.textContaining('مدينتك:'), findsNothing);
    expect(find.text('أمانة العاصمة'), findsWidgets);
    expect(find.text('بني الحارث'), findsOneWidget);
    expect(find.textContaining('1,200'), findsWidgets);
    // District without its own fee falls back to the city fee.
    expect(find.text('شعوب'), findsOneWidget);
    // City/district with no fee at all are hidden entirely
    // (Ahmed, 2026-12-30): no «غير محدد بعد», never 0.
    expect(find.text('غير محدد بعد'), findsNothing);
    expect(find.text('القاهرة'), findsNothing);
    expect(find.textContaining('0 ريال'), findsNothing);
    // Intercity section still there.
    expect(find.text('أسعار الشحن بين المدن'), findsOneWidget);
    expect(find.text('أمانة العاصمة ← تعز'), findsOneWidget);

    // Search narrows to the matching priced district's city;
    // an unpriced district never surfaces through search.
    await tester.enterText(find.byType(TextField), 'القاهرة');
    await tester.pumpAndSettle();
    // Only the search field itself carries the word; no card.
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.text('تعز'), findsNothing);
    await tester.enterText(find.byType(TextField), 'شعوب');
    await tester.pumpAndSettle();
    expect(find.text('شعوب'), findsWidgets);
    expect(find.text('بني الحارث'), findsNothing);
  });

  testWidgets('own unpriced city from saved address shows first', (
    tester,
  ) async {
    // Saved address in تعز (no price) wins over profile city.
    client.on('/customer/addresses', () {
      return {
        'data': {
          'id': 1,
          'city_id': 2,
          'district_id': 20,
          'address_line': 'حي',
        },
      };
    });
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 1.0;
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
        home: PricesScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('مدينتك:'), findsNothing);
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.text('غير محدد بعد'), findsWidgets);
    // His city card sits above the priced capital card.
    expect(
      tester.getTopLeft(find.text('تعز').first).dy,
      lessThan(tester.getTopLeft(find.text('أمانة العاصمة').first).dy),
    );
    // Search still works.
    await tester.enterText(find.byType(TextField), 'أمانة');
    await tester.pumpAndSettle();
    expect(find.text('أمانة العاصمة'), findsWidgets);
  });
}
