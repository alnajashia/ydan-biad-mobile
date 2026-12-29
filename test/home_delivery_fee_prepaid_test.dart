import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/home_delivery_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';

/// «رسوم التوصيل إلى المنزل» (Ahmed, 2026-12-28): PAID, never
/// free — district delivery price, else city price; shown before
/// the request, separate from the shipment price. Sender may
/// prepay («أدفع رسوم توصيل المستلم إلى منزله»); then the
/// recipient's request is 0 («مدفوعة من المرسل»).
void main() {
  final cities = [
    ReferenceCity.fromJson({
      'id': 2,
      'name_ar': 'تعز',
      'delivery_price': 800,
      'districts': [
        {'id': 21, 'city_id': 2, 'name_ar': 'القاهرة', 'delivery_price': 500},
        {'id': 22, 'city_id': 2, 'name_ar': 'المظفر'},
      ],
    }),
    ReferenceCity.fromJson({
      'id': 5,
      'name_ar': 'الحديدة',
      'districts': [
        {'id': 51, 'city_id': 5, 'name_ar': 'الحوك'},
      ],
    }),
  ];

  group('homeDeliveryFeeFor — district else city', () {
    test('district price wins over city price', () {
      expect(homeDeliveryFeeFor(cities, cityId: 2, districtId: 21), 500);
    });
    test('city price when district has none', () {
      expect(homeDeliveryFeeFor(cities, cityId: 2, districtId: 22), 800);
    });
    test('null (never 0/free) when neither is set', () {
      expect(homeDeliveryFeeFor(cities, cityId: 5, districtId: 51), isNull);
    });
    test('delivery_price parses as string decimal too', () {
      final city = ReferenceCity.fromJson({
        'id': 1,
        'name_ar': 'عدن',
        'delivery_price': '1000.00',
        'districts': [
          {'id': 11, 'city_id': 1, 'name_ar': 'كريتر', 'delivery_price': '700'},
        ],
      });
      expect(city.deliveryPrice, 1000);
      expect(city.districts.single.deliveryPrice, 700);
      expect(city.toJson()['delivery_price'], 1000);
    });
  });

  group('RemoteShipment home_delivery_fee amount', () {
    Map<String, dynamic> base() => {
      'id': 7,
      'tracking_number': 'YD-0007',
      'status': 'at_destination_branch',
      'recipient_name': 'أحمد',
      'recipient_phone': '777000000',
    };

    test('parses home_delivery_fee amount', () {
      final s = RemoteShipment.fromJson({
        ...base(),
        'home_delivery_fee': 500,
        'delivery_fee': 500,
      });
      expect(s.deliveryFee, 500);
      expect(s.homeDeliveryFeeLabel, '500 ريال');
      expect(s.homeDeliveryPrepaidBySender, isFalse);
    });

    test('prepaid by sender: label is «مدفوعة من المرسل»', () {
      final s = RemoteShipment.fromJson({
        ...base(),
        'home_delivery_fee': 500,
        'sender_pays_home_delivery': true,
      });
      expect(s.homeDeliveryPrepaidBySender, isTrue);
      expect(s.homeDeliveryFeeLabel, 'مدفوعة من المرسل');
    });

    test('no fee yet: null, never مجاني/0', () {
      final s = RemoteShipment.fromJson(base());
      expect(s.deliveryFee, isNull);
      expect(s.homeDeliveryFeeLabel, isNull);
    });
  });

  group('sender prepaid toggle in create body', () {
    test('default off sends false', () {
      final body = CustomerApiService.buildCreateShipmentBody(
        const ShipmentDraft(recipientName: 'أحمد', recipientPhone: '777000000'),
      );
      expect(body['sender_pays_home_delivery'], isFalse);
    });
    test('on sends true', () {
      final body = CustomerApiService.buildCreateShipmentBody(
        const ShipmentDraft(
          recipientName: 'أحمد',
          recipientPhone: '777000000',
          homeDeliveryPrepaidBySender: true,
        ),
      );
      expect(body['sender_pays_home_delivery'], isTrue);
    });
  });
  homeDeliveryFeeWidgetTests();
}

class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function(Object?)> handlers = {};
  void on(String method, String path, Object? Function(Object?) fn) =>
      handlers['$method $path'] = fn;
  Object? _call(String m, String path, Object? d) => handlers['$m $path']!(d);
  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => _call('GET', path, queryParameters);
  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async => _call('POST', path, data);
  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PUT', path, data);
  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PATCH', path, data);
  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => _call('DELETE', path, data);
  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async => throw UnimplementedError();
  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int, int)? onProgress,
    CancelToken? cancelToken,
  }) async => _call('UPLOAD', path, fields);
}

void homeDeliveryFeeWidgetTests() {
  Future<void> pump(WidgetTester tester, {required bool prepaid}) async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    final client = _FakeApiClient();
    client.on(
      'GET',
      '/customer/profile',
      (_) => {
        'customer': {
          'city_id': 2,
          'district_id': 21,
          'current_address': 'شارع جمال',
        },
      },
    );
    client.on('GET', '/customer/addresses', (_) => {'data': []});
    client.on(
      'GET',
      '/customer/reference/cities',
      (_) => {
        'data': [
          {
            'id': 2,
            'name_ar': 'تعز',
            'delivery_price': 800,
            'districts': [
              {
                'id': 21,
                'city_id': 2,
                'name_ar': 'القاهرة',
                'delivery_price': 500,
              },
            ],
          },
        ],
      },
    );
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: HomeDeliveryScreen(
          shipment: RemoteShipment(
            id: 7,
            trackingNumber: 'YD-0007',
            status: 'at_destination_branch',
            recipientName: 'أحمد',
            recipientPhone: '777000000',
            homeDeliveryPrepaidBySender: prepaid,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('fee shown clearly before request, recipient pays it', (
    tester,
  ) async {
    await pump(tester, prepaid: false);
    expect(find.text('رسوم التوصيل إلى المنزل'), findsOneWidget);
    expect(find.text('500 ريال'), findsOneWidget);
    // Fee explanation behind the info icon, not under the card.
    expect(find.textContaining('يدفع المستلم هذه الرسوم فقط'), findsNothing);
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.textContaining('يدفع المستلم هذه الرسوم فقط'), findsOneWidget);
  });

  testWidgets('prepaid: recipient sees 0 «مدفوعة من المرسل»', (tester) async {
    await pump(tester, prepaid: true);
    expect(find.text('رسوم التوصيل إلى المنزل'), findsOneWidget);
    expect(find.text('0 ريال'), findsOneWidget);
    expect(find.text('مدفوعة من المرسل'), findsOneWidget);
    expect(find.text('500 ريال'), findsNothing);
  });
}
