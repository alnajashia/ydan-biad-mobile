import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';

/// INT-003: registration identity images upload DIRECTLY to
/// Cloudflare R2 — presign-registration (with `file_size`) →
/// presigned PUT of the raw bytes → JSON /register carrying
/// only the returned `path` strings. Multipart FormData is
/// the fallback whenever the direct path cannot complete
/// (`direct_upload: false`, malformed presign, presign 5xx,
/// any PUT failure); only named user-actionable refusals
/// (unverified phone, oversized image, rate limit) propagate.

class _Call {
  _Call(this.method, this.path, this.data, {this.public, this.headers});
  final String method;
  final String path;
  final Object? data;
  final bool? public;
  final Map<String, String>? headers;
}

class _FakeApiClient implements ApiClient {
  final List<_Call> calls = [];
  final Map<String, Object? Function(Object? data)> handlers = {};
  Object? putError;

  void on(String method, String path, Object? Function(Object? data) fn) {
    handlers['$method $path'] = fn;
  }

  Object? _call(String method, String path, Object? data, {bool? public}) {
    calls.add(_Call(method, path, data, public: public));
    final fn = handlers['$method $path'];
    if (fn == null) throw UnimplementedError('$method $path');
    return fn(data);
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
  }) async => _call('POST', path, data, public: public);

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async {
    calls.add(_Call('PUT_FILE', url, filePath, headers: headers));
    if (putError != null) throw putError!;
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => _call('GET', path, queryParameters, public: public);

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
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => _call('UPLOAD', path, fields);
}

void main() {
  late Directory dir;
  late File front;
  late File back;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('int003_');
    front = File('${dir.path}/front.jpg');
    await front.writeAsBytes(List.filled(1234, 7));
    back = File('${dir.path}/back.png');
    await back.writeAsBytes(List.filled(567, 9));
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  RegistrationData data() => RegistrationData(
    fullName: 'أحمد',
    phone: '771234567',
    password: 'secret123',
    phoneVerificationToken: 'tok-123',
    identityNumber: '123',
    identityExpiryDate: '2030-01-01',
    identityFrontImagePath: front.path,
    identityBackImagePath: back.path,
    cityId: 2,
    districtId: 5,
    residenceAddress: 'شارع جمال، عمارة 4',
  );

  Map<String, dynamic> userJson() => {
    'user': {
      'id': 2,
      'full_name': 'أحمد',
      'phone': '771234567',
      'status': 'suspended',
      'role': 'customer',
    },
  };

  test('presigns with file_size, PUTs bytes, registers JSON paths', () async {
    final client = _FakeApiClient();
    var presigns = 0;
    client.on('POST', '/uploads/presign-registration', (data) {
      presigns++;
      final body = data as Map;
      expect(body['phone'], '771234567');
      expect(body['phone_verification_token'], 'tok-123');
      if (presigns == 1) {
        expect(body['content_type'], 'image/jpeg');
        expect(body['file_size'], 1234);
        return {
          'direct_upload': true,
          'upload_url': 'https://r2.example/front?sig=a',
          'method': 'PUT',
          'headers': {'Content-Type': 'image/jpeg'},
          'path': 'identity/2026/12/front-uuid.jpg',
          'expires_in_seconds': 600,
        };
      }
      expect(body['content_type'], 'image/png');
      expect(body['file_size'], 567);
      return {
        'direct_upload': true,
        'upload_url': 'https://r2.example/back?sig=b',
        'method': 'PUT',
        'headers': {'Content-Type': 'image/png'},
        'path': 'identity/2026/12/back-uuid.png',
        'expires_in_seconds': 600,
      };
    });
    client.on('POST', '/register', (data) {
      expect(data, isA<Map<String, dynamic>>());
      expect(data, isNot(isA<FormData>()));
      final body = data as Map;
      expect(body['identity_front_image'], 'identity/2026/12/front-uuid.jpg');
      expect(body['identity_back_image'], 'identity/2026/12/back-uuid.png');
      expect(body['phone_verification_token'], 'tok-123');
      expect(body['city_id'], 2);
      expect(body['district_id'], 5);
      return userJson();
    });

    final user = await AuthRemoteDataSource(client).register(data());
    expect(user.id, 2);
    expect(client.calls.map((c) => '${c.method} ${c.path}').toList(), [
      'POST /uploads/presign-registration',
      'PUT_FILE https://r2.example/front?sig=a',
      'POST /uploads/presign-registration',
      'PUT_FILE https://r2.example/back?sig=b',
      'POST /register',
    ]);
    // Presign + register stay public (pre-login), and each PUT
    // carries exactly the presigned headers for its own file.
    expect(client.calls[0].public, isTrue);
    expect(client.calls[4].public, isTrue);
    expect(client.calls[1].data, front.path);
    expect(client.calls[1].headers, {'Content-Type': 'image/jpeg'});
    expect(client.calls[3].data, back.path);
    expect(client.calls[3].headers, {'Content-Type': 'image/png'});
  });

  test('direct_upload:false (HTTP 400) falls back to FormData', () async {
    final client = _FakeApiClient();
    client.on('POST', '/uploads/presign-registration', (_) {
      throw ServerException(
        const ErrorModel(
          statusCode: 400,
          message: 'Direct R2 upload is only available…',
          directUpload: false,
        ),
      );
    });
    client.on('POST', '/register', (data) {
      expect(data, isA<FormData>());
      final form = data as FormData;
      final fields = Map.fromEntries(form.fields);
      expect(fields['phone_verification_token'], 'tok-123');
      expect(fields['city_id'], '2');
      expect(
        form.files.map((f) => f.key),
        containsAll(['identity_front_image', 'identity_back_image']),
      );
      return userJson();
    });

    final user = await AuthRemoteDataSource(client).register(data());
    expect(user.id, 2);
    expect(client.calls.where((c) => c.method == 'PUT_FILE'), isEmpty);
  });

  test('direct_upload:false in a 200 body also falls back', () async {
    final client = _FakeApiClient();
    client.on(
      'POST',
      '/uploads/presign-registration',
      (_) => {'direct_upload': false},
    );
    client.on('POST', '/register', (data) {
      expect(data, isA<FormData>());
      return userJson();
    });

    final user = await AuthRemoteDataSource(client).register(data());
    expect(user.id, 2);
    expect(client.calls.where((c) => c.method == 'PUT_FILE'), isEmpty);
  });

  test('other presign failures propagate — no FormData fallback', () async {
    final client = _FakeApiClient();
    client.on('POST', '/uploads/presign-registration', (_) {
      throw ValidationException(
        const ErrorModel(
          statusCode: 422,
          message: 'The phone number has not been verified.',
        ),
      );
    });
    client.on('POST', '/register', (_) => userJson());

    await expectLater(
      AuthRemoteDataSource(client).register(data()),
      throwsA(isA<ValidationException>()),
    );
    expect(client.calls.where((c) => c.path == '/register'), isEmpty);
  });

  test('PUT failure falls back to FormData register', () async {
    final client = _FakeApiClient();
    client.on('POST', '/uploads/presign-registration', (_) {
      return {
        'direct_upload': true,
        'upload_url': 'https://r2.example/front?sig=a',
        'headers': {'Content-Type': 'image/jpeg'},
        'path': 'identity/2026/12/front-uuid.jpg',
      };
    });
    client.putError = ServerException(
      const ErrorModel(statusCode: 403, message: 'Signature mismatch'),
    );
    client.on('POST', '/register', (data) {
      expect(data, isA<FormData>());
      final form = data as FormData;
      expect(
        form.files.map((f) => f.key),
        containsAll(['identity_front_image', 'identity_back_image']),
      );
      return userJson();
    });

    final user = await AuthRemoteDataSource(client).register(data());
    expect(user.id, 2);
  });

  test('presign 5xx falls back to FormData register', () async {
    final client = _FakeApiClient();
    client.on('POST', '/uploads/presign-registration', (_) {
      throw ServerException(
        const ErrorModel(statusCode: 500, message: 'Server Error'),
      );
    });
    client.on('POST', '/register', (data) {
      expect(data, isA<FormData>());
      return userJson();
    });

    final user = await AuthRemoteDataSource(client).register(data());
    expect(user.id, 2);
    expect(client.calls.where((c) => c.method == 'PUT_FILE'), isEmpty);
  });

  test('malformed presign body falls back to FormData', () async {
    final client = _FakeApiClient();
    client.on(
      'POST',
      '/uploads/presign-registration',
      (_) => {'direct_upload': true},
    );
    client.on('POST', '/register', (data) {
      expect(data, isA<FormData>());
      return userJson();
    });

    final user = await AuthRemoteDataSource(client).register(data());
    expect(user.id, 2);
  });

  test('oversized identity image gets a clear Arabic message', () async {
    final client = _FakeApiClient();
    client.on('POST', '/uploads/presign-registration', (_) {
      throw ValidationException(
        const ErrorModel(
          statusCode: 422,
          message: 'The file size field must not be greater than 5242880.',
          fieldErrors: {
            'file_size': ['The file size field must not be greater than 5242880.'],
          },
        ),
      );
    });
    client.on('POST', '/register', (_) => userJson());

    await expectLater(
      AuthRemoteDataSource(client).register(data()),
      throwsA(
        isA<ServerException>().having(
          (e) => e.message,
          'message',
          'صورة الهوية كبيرة جداً، اختر صورة أصغر وحاول مجدداً.',
        ),
      ),
    );
    expect(client.calls.where((c) => c.path == '/register'), isEmpty);
  });

  test('ErrorModel parses the direct_upload flag', () {
    final model = ErrorModel.fromResponse(400, {
      'direct_upload': false,
      'message': 'nope',
    });
    expect(model.directUpload, isFalse);
    expect(ErrorModel.fromResponse(422, {'message': 'x'}).directUpload, isNull);
  });
}
