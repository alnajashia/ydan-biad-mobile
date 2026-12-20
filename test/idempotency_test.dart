import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/network/idempotency.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';

class _RecordingApiClient implements ApiClient {
  final List<String?> keys = [];
  int failuresLeft = 0;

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
    keys.add(idempotencyKey);
    if (failuresLeft > 0) {
      failuresLeft--;
      throw StateError('response lost');
    }
    return {
      'address': {
        'id': 1,
        'label': 'المنزل',
        'city_id': 3,
        'address_line': 'شارع الملكة أروى',
        'is_default': true,
      },
    };
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => null;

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
  }) async => null;
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  group('SubmissionIdempotency', () {
    test('mints UUID v4 keys', () {
      expect(newIdempotencyKey(), matches(_uuid));
      expect(newIdempotencyKey(), isNot(newIdempotencyKey()));
    });

    test('reuses only for the same submission, new after complete', () {
      final keys = SubmissionIdempotency();
      final first = keys.keyFor('create-shipment', {'a': 1, 'b': 2});
      // Same payload (any key order) = retry of same submission.
      expect(keys.keyFor('create-shipment', {'b': 2, 'a': 1}), first);
      // Edited payload = new submission, new key.
      expect(keys.keyFor('create-shipment', {'a': 9, 'b': 2}), isNot(first));
      // After success the next identical submission is new.
      final second = keys.keyFor('create-shipment', {'a': 9, 'b': 2});
      keys.complete('create-shipment');
      expect(keys.keyFor('create-shipment', {'a': 9, 'b': 2}), isNot(second));
      // Scopes are independent.
      expect(keys.keyFor('save-address', {'a': 9, 'b': 2}), isNot(second));
    });
  });

  group('creation POSTs carry Idempotency-Key', () {
    test('saveAddress retry reuses, success and edit mint new', () async {
      final client = _RecordingApiClient()..failuresLeft = 1;
      final api = CustomerApiService(client);

      await expectLater(
        api.saveAddress(label: 'المنزل', cityId: 3, addressLine: 'شارع أ'),
        throwsStateError,
      );
      await api.saveAddress(label: 'المنزل', cityId: 3, addressLine: 'شارع أ');
      expect(client.keys[0], matches(_uuid));
      expect(client.keys[1], client.keys[0], reason: 'retry reuses key');

      await api.saveAddress(label: 'المنزل', cityId: 3, addressLine: 'شارع أ');
      expect(
        client.keys[2],
        isNot(client.keys[1]),
        reason: 'new after success',
      );

      await api.saveAddress(label: 'المنزل', cityId: 3, addressLine: 'شارع ب');
      expect(client.keys[3], isNot(client.keys[2]), reason: 'edit mints new');
    });
  });
}
