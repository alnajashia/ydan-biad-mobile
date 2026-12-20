import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';

/// Scripted transport in the same style as phase8_customer_test:
/// handlers keyed by `METHOD path`, no network, no sample data.
class _FakeApiClient implements ApiClient {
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
  }) async => throw UnimplementedError('putFileToPresignedUrl');

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => _call('UPLOAD', path, fields);
}

const _cities = [
  ReferenceCity(
    id: 3,
    nameAr: 'عدن',
    code: 'aden',
    districts: [
      ReferenceDistrict(id: 7, cityId: 3, nameAr: 'التواهي', code: 'al_tawahi'),
      ReferenceDistrict(id: 8, cityId: 3, nameAr: 'المعلا', code: 'al_maalla'),
    ],
  ),
  ReferenceCity(id: 5, nameAr: 'صنعاء', code: 'sanaa'),
];

void main() {
  group('SavedAddress ids', () {
    test('parses city_id/district_id and codes, keeps the street line', () {
      final a = SavedAddress.fromJson({
        'id': 11,
        'label': 'المنزل',
        'city_id': 3,
        'district_id': 7,
        'city_code': 'aden',
        'district_code': 'al_tawahi',
        'address_line': 'شارع الملكة أروى، عمارة النور، شقة 4',
        'is_default': true,
      });
      expect(a.cityId, 3);
      expect(a.districtId, 7);
      expect(a.cityCode, 'aden');
      expect(a.districtCode, 'al_tawahi');
      expect(a.addressLine, 'شارع الملكة أروى، عمارة النور، شقة 4');
      expect(a.isDefault, isTrue);
    });

    test('names resolve from the catalog by id, then by code', () {
      const byId = SavedAddress(
        id: 1,
        label: 'المنزل',
        cityId: 3,
        districtId: 7,
        addressLine: 'x',
      );
      expect(byId.cityName(_cities), 'عدن');
      expect(byId.districtName(_cities), 'التواهي');

      const byCode = SavedAddress(
        id: 2,
        label: 'العمل',
        cityCode: 'aden',
        districtCode: 'al_maalla',
        addressLine: 'x',
      );
      expect(byCode.cityName(_cities), 'عدن');
      expect(byCode.districtName(_cities), 'المعلا');

      const unknown = SavedAddress(id: 3, label: 'x', addressLine: 'x');
      expect(unknown.cityName(_cities), isNull);
      expect(unknown.districtName(_cities), isNull);
    });

    test(
      'saveAddress upserts: sends city_id/district_id, no name strings',
      () async {
        final client = _FakeApiClient();
        client.on('POST', '/customer/addresses', (data) {
          return {
            'address': {
              'id': 11,
              'label': 'المنزل',
              'city_id': 3,
              'district_id': 7,
              'city_code': 'aden',
              'district_code': 'al_tawahi',
              'address_line': 'شارع الملكة أروى',
              'is_default': true,
            },
          };
        });
        final api = CustomerApiService(client);

        final created = await api.saveAddress(
          label: 'المنزل',
          cityId: 3,
          districtId: 7,
          addressLine: 'شارع الملكة أروى',
        );

        expect(created.cityId, 3);
        expect(created.districtId, 7);
        final sent = client.calls.single.$3 as Map;
        expect(sent['city_id'], 3);
        expect(sent['district_id'], 7);
        expect(sent.containsKey('city'), isFalse);
        expect(sent.containsKey('district'), isFalse);
        expect(sent['address_line'], 'شارع الملكة أروى');
        expect(sent['is_default'], isTrue);
      },
    );

    test('getAddress returns the one address, default wins', () async {
      final client = _FakeApiClient();
      client.on('GET', '/customer/addresses', (data) {
        return {
          'data': [
            {'id': 1, 'label': 'قديم', 'address_line': 'x'},
            {
              'id': 2,
              'label': 'المنزل',
              'city_id': 3,
              'address_line': 'شارع الملكة أروى',
              'is_default': true,
            },
          ],
        };
      });
      final address = await CustomerApiService(client).getAddress();
      expect(address?.id, 2);
      expect(address?.addressLine, 'شارع الملكة أروى');
    });

    test('getAddress returns null when none is saved', () async {
      final client = _FakeApiClient();
      client.on('GET', '/customer/addresses', (data) => {'data': []});
      expect(await CustomerApiService(client).getAddress(), isNull);
    });
  });
}
