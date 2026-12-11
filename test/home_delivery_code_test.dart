import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/home_delivery_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

/// Scripted transport: handlers keyed by `METHOD path`, so every
/// test runs against the ApiClient boundary with no network and no
/// sample data (same pattern as phase8_customer_test.dart).
class FakeApiClient implements ApiClient {
  final Map<String, Object? Function(Object? data)> handlers = {};
  final List<(String, String, Object?)> calls = [];

  void on(String method, String path, Object? Function(Object? data) fn) {
    handlers['$method $path'] = fn;
  }

  Object? _call(String method, String path, Object? data) {
    calls.add((method, path, data));
    final fn = handlers['$method $path'];
    if (fn == null) throw UnimplementedError('$method $path');
    return fn(data);
  }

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
  }) async =>
      _call('DELETE', path, data);

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async =>
      _call('UPLOAD', path, fields);
}

void main() {
  group('reference code parsing', () {
    test('ReferenceCity parses and round-trips code', () {
      final city = ReferenceCity.fromJson({
        'id': 5,
        'name_ar': 'الحديدة',
        'name_en': 'Al Hudaydah',
        'code': 'al_hudaydah',
        'districts': [
          {
            'id': 51,
            'city_id': 5,
            'name_ar': 'الحوك',
            'name_en': 'Al Hawk',
            'code': 'al_hawk',
          },
        ],
      });
      expect(city.code, 'al_hudaydah');
      expect(city.districts.single.code, 'al_hawk');
      final json = city.toJson();
      expect(json['code'], 'al_hudaydah');
      expect((json['districts'] as List).single['code'], 'al_hawk');
    });

    test('ReferenceCity omits code from toJson when absent', () {
      const city = ReferenceCity(id: 2, nameAr: 'تعز');
      expect(city.code, isNull);
      expect(city.toJson().containsKey('code'), isFalse);
    });

    test('CustomerProfile parses city_code and district_code', () {
      final nested = CustomerProfile.fromJson({
        'customer': {
          'city': 'تعز',
          'district': 'القاهرة',
          'city_code': 'taiz',
          'district_code': 'al_qahirah',
          'current_address': 'شارع جمال',
        },
      });
      expect(nested.cityCode, 'taiz');
      expect(nested.districtCode, 'al_qahirah');

      final flat = CustomerProfile.fromJson({
        'city_code': 'aden',
        'district_code': 'crater',
        'current_address': 'شارع',
      });
      expect(flat.cityCode, 'aden');
      expect(flat.districtCode, 'crater');

      const legacy = CustomerProfile(city: 'تعز');
      expect(legacy.cityCode, isNull);
      expect(legacy.districtCode, isNull);
    });
  });

  group('home delivery — code-first resolution', () {
    late FakeApiClient client;

    const citiesPayload = {
      'data': [
        {
          'id': 2,
          'name_ar': 'تعز',
          'name_en': 'Taiz',
          'code': 'taiz',
          'districts': [
            {
              'id': 21,
              'city_id': 2,
              'name_ar': 'القاهرة',
              'name_en': 'Al Qahirah',
              'code': 'al_qahirah',
            },
          ],
        },
        {
          'id': 5,
          'name_ar': 'الحديدة',
          'name_en': 'Al Hudaydah',
          'code': 'al_hudaydah',
          'districts': [
            {
              'id': 51,
              'city_id': 5,
              'name_ar': 'الحوك',
              'name_en': 'Al Hawk',
              'code': 'al_hawk',
            },
          ],
        },
      ],
    };

    Future<void> pumpHomeDelivery(
      WidgetTester tester,
      Map<String, dynamic> profileCustomer,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await sl.reset();
      client = FakeApiClient();
      client.on('GET', '/customer/profile', (_) {
        return {'customer': profileCustomer};
      });
      client.on('GET', '/customer/addresses', (_) => {'data': []});
      client.on('GET', '/customer/reference/cities', (_) => citiesPayload);
      client.on('POST', '/customer/shipments/7/request-home-delivery', (_) {
        return {
          'id': 7,
          'tracking_number': 'YD-0007',
          'status': 'awaiting_delivery',
          'recipient_name': 'أحمد',
          'recipient_phone': '777000000',
        };
      });
      sl.registerSingleton<CustomerApiService>(CustomerApiService(client));

      tester.view.physicalSize = const Size(1080, 2400);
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
          home: HomeDeliveryScreen(
            shipment: RemoteShipment(
              id: 7,
              trackingNumber: 'YD-0007',
              status: 'awaiting_delivery',
              recipientName: 'أحمد',
              recipientPhone: '777000000',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<Map<String, dynamic>> confirmAndReadPostedData(
      WidgetTester tester,
    ) async {
      await tester.tap(find.text('تأكيد التوصيل للمنزل'));
      await tester.pumpAndSettle();
      final post = client.calls.firstWhere((c) => c.$1 == 'POST');
      expect(post.$2, '/customer/shipments/7/request-home-delivery');
      return Map<String, dynamic>.from(post.$3 as Map);
    }

    testWidgets('code wins over a misleading stored name', (tester) async {
      // The stored names point at Taiz, but the codes point at
      // Al Hudaydah — the code must decide, not the name.
      await pumpHomeDelivery(tester, {
        'city': 'تعز',
        'district': 'القاهرة',
        'city_code': 'al_hudaydah',
        'district_code': 'al_hawk',
        'current_address': 'شارع الميناء، عمارة 2',
      });
      final data = await confirmAndReadPostedData(tester);
      expect(data['city_id'], 5);
      expect(data['district_id'], 51);
      expect(data['address_details'], 'شارع الميناء، عمارة 2');
    });

    testWidgets('legacy name fallback still works without codes', (
      tester,
    ) async {
      await pumpHomeDelivery(tester, {
        'city': 'تعز',
        'district': 'القاهرة',
        'current_address': 'شارع جمال',
      });
      final data = await confirmAndReadPostedData(tester);
      expect(data['city_id'], 2);
      expect(data['district_id'], 21);
      expect(data['address_details'], 'شارع جمال');
    });
  });
}
