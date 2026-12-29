import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/constants/storage_keys.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/network/dio_api_client.dart';
import 'package:ydan_biad/core/network/network_info.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_payload.dart';
import 'package:ydan_biad/core/storage/cache_helper.dart';

Map<String, dynamic> _payloadJson() => {
  'version': 'v123',
  'statuses': {
    'shipment': [
      {
        'code': 'awaiting_pickup',
        'label_ar': 'عند المرسل',
        'label_en': 'With the Sender',
        'color': '#b45309',
        'order': 1,
      },
      {
        'code': 'in_transit',
        'label_ar': 'في الطريق إلى فرع التسليم',
        'label_en': 'On Its Way to the Delivery Branch',
        'color': '#0f7668',
        'order': 4,
      },
    ],
    'task': [],
    'account': [],
    'request': [
      {
        'code': 'pending',
        'label_ar': 'بانتظار المراجعة',
        'label_en': 'Pending Review',
        'order': 1,
      },
    ],
  },
  'company': {
    'name_ar': 'يد بيد',
    'name_en': '',
    'phone': '777000000',
    'whatsapp': '',
    'working_hours_ar': '9 صباحاً - 9 مساءً',
    'working_hours_en': '',
  },
  'terms': {'ar': 'نص الشروط من الخادم', 'en': ''},
  'faq': [
    {'question_ar': 'سؤال؟', 'answer_ar': 'جواب.'},
  ],
  'limits': {
    'password_min': 8,
    'otp_attempts': 5,
    'otp_ttl_minutes': 10,
    'max_parcel_weight_kg': 5000,
  },
};

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);
  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeApiClient implements ApiClient {
  Object? Function(String path)? onGet;
  bool failOffline = false;
  int posts = 0;

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    if (failOffline) throw const NoInternetException();
    return onGet?.call(path);
  }

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
  }) async {
    posts++;
    return const {};
  }

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => const {};

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => const {};

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => const {};

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async {}

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => const {};
}

class _OfflineNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    OfflineState.clearStale();
    ReferenceStore.instance = null;
  });

  test('fallback payload carries settled terminology, no invented '
      'company contacts', () {
    final fallback = ReferencePayload.fallback;
    expect(fallback.isFallback, isTrue);
    expect(
      fallback.statusLabel('shipment', 'awaiting_pickup', 'ar'),
      'عند المرسل',
    );
    expect(
      fallback.statusLabel('shipment', 'at_destination_branch', 'ar'),
      'في فرع التسليم',
    );
    expect(fallback.companyPhone, isEmpty);
    expect(fallback.termsAr, isEmpty);
    expect(fallback.limits.passwordMin, 8);
    expect(fallback.limits.otpAttempts, isNull);
  });

  test('payload parses statuses/company/terms/faq/limits', () {
    final payload = ReferencePayload.fromJson(_payloadJson());
    expect(payload.version, 'v123');
    expect(
      payload.statusLabel('shipment', 'in_transit', 'ar'),
      'في الطريق إلى فرع التسليم',
    );
    expect(payload.statusLabel('request', 'pending', 'en'), 'Pending Review');
    expect(payload.companyPhone, '777000000');
    expect(payload.terms('ar'), 'نص الشروط من الخادم');
    expect(payload.faq.single.questionAr, 'سؤال؟');
    expect(payload.limits.otpAttempts, 5);
    expect(payload.limits.maxParcelWeightKg, 5000);
  });

  test('reference store caches payload + ETag, then 304 keeps it', () async {
    final cache = await CacheHelper.create();
    var calls = 0;
    final adapter = _FakeAdapter((options) {
      calls++;
      if (calls == 1) {
        return ResponseBody.fromString(
          jsonEncode(_payloadJson()),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'etag': ['"ref-all-v123"'],
          },
        );
      }
      expect(options.headers['If-None-Match'], '"ref-all-v123"');
      return ResponseBody.fromString('', 304);
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'))
      ..httpClientAdapter = adapter;
    final store = ReferenceStore(dio, cache);
    await store.refresh();
    expect(store.payload.value.version, 'v123');
    expect(
      cache.getJson(StorageKeys.cachedReference)?['etag'],
      '"ref-all-v123"',
    );

    await store.refresh();
    expect(calls, 2);
    expect(store.payload.value.version, 'v123');

    // A fresh store (app restart, offline) loads the cache.
    final restarted = ReferenceStore(dio, cache);
    expect(restarted.payload.value.companyPhone, '777000000');
    expect(ReferenceStore.current.terms('ar'), 'نص الشروط من الخادم');
  });

  test('reference refresh offline keeps fallback, never throws', () async {
    final cache = await CacheHelper.create();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'))
      ..httpClientAdapter = _FakeAdapter(
        (_) => throw DioException.connectionError(
          requestOptions: RequestOptions(path: '/reference'),
          reason: 'offline',
        ),
      );
    final store = ReferenceStore(dio, cache);
    await store.refresh();
    expect(store.payload.value.isFallback, isTrue);
  });

  test('offline reads serve cached shipments/details/address and '
      'mark stale', () async {
    final cache = await CacheHelper.create();
    final client = _FakeApiClient();
    final service = CustomerApiService(client, cache);
    final shipment = {
      'id': 7,
      'tracking_number': 'YB-7',
      'status': 'in_transit',
      'recipient_name': 'مستلم',
      'recipient_phone': '777111222',
    };
    client.onGet = (path) => switch (path) {
      '/customer/shipments' => {
        'data': [shipment],
        'counts': {'in_transit': 1},
        'meta': {'last_page': 1},
      },
      '/customer/shipments/7' => {'shipment': shipment},
      '/customer/addresses' => {
        'data': {
          'id': 3,
          'label': 'المنزل',
          'city_id': 1,
          'address_line': 'حي الجمهوري',
        },
      },
      '/customer/dashboard' => {
        'stats': {'in_transit': 1},
        'latest_shipments': [shipment],
        'unread_notifications': 2,
      },
      '/customer/profile' => {
        'customer': {'city_id': 1, 'current_address': 'تعز'},
      },
      '/customer/notifications' => {
        'data': [
          {
            'id': 1,
            'title': 'عنوان',
            'body': 'نص',
            'created_at': '2026-12-29T10:00:00Z',
            'is_read': false,
          },
        ],
      },
      _ => const {},
    };

    final online = await service.getShipments();
    expect(online.shipments.single.trackingNumber, 'YB-7');
    await service.getShipment(7);
    await service.getAddress();
    await service.getDashboard();
    await service.getProfile();
    await service.getNotifications();
    expect(OfflineState.staleServed.value, isFalse);

    client.failOffline = true;
    final cached = await service.getShipments();
    expect(cached.shipments.single.id, 7);
    expect(cached.counts['in_transit'], 1);
    expect(OfflineState.staleServed.value, isTrue);
    expect((await service.getShipment(7)).status, 'in_transit');
    expect((await service.getAddress())?.addressLine, 'حي الجمهوري');
    expect((await service.getDashboard()).inTransit, 1);
    expect((await service.getProfile()).cityId, 1);
    expect((await service.getNotifications()).single.title, 'عنوان');
  });

  test('offline read with no cache rethrows, server refusal is '
      'never masked by cache', () async {
    final cache = await CacheHelper.create();
    final client = _FakeApiClient()..failOffline = true;
    final service = CustomerApiService(client, cache);
    await expectLater(
      service.getShipments(),
      throwsA(isA<NoInternetException>()),
    );
    expect(OfflineState.staleServed.value, isFalse);
  });

  test('mutations are online-only: offline throws and nothing '
      'is sent or queued', () async {
    final adapter = _FakeAdapter((_) => ResponseBody.fromString('{}', 200));
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'))
      ..httpClientAdapter = adapter;
    final client = DioApiClient(dio, networkInfo: _OfflineNetworkInfo());
    await expectLater(
      client.post('/customer/shipments', data: const {}),
      throwsA(isA<NoInternetException>()),
    );
    await expectLater(
      client.delete('/customer/shipments/7'),
      throwsA(isA<NoInternetException>()),
    );
    expect(adapter.requests, isEmpty);
  });
}
