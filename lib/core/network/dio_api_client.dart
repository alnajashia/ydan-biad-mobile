import 'dart:io';

import 'package:dio/dio.dart';

import '../errors/dio_error_mapper.dart';
import '../errors/exceptions.dart';
import 'api_client.dart';
import 'network_info.dart';

class DioApiClient implements ApiClient {
  DioApiClient(this._dio, {NetworkInfo? networkInfo})
    : _networkInfo = networkInfo;
  final Dio _dio;

  /// When wired, every mutation is gated on live connectivity:
  /// offline it fails immediately with «غير متصل بالإنترنت»
  /// and is NEVER queued for later sending. Reads are not
  /// gated — cached data may serve them offline.
  final NetworkInfo? _networkInfo;

  Future<void> _requireOnline() async {
    final info = _networkInfo;
    if (info == null) return;
    bool connected;
    try {
      connected = await info.isConnected;
    } catch (_) {
      // A connectivity probe failure must not block the call;
      // the request itself will surface the real error.
      return;
    }
    if (!connected) throw const NoInternetException();
  }

  Options _options({required bool public, String? idempotencyKey}) => Options(
    extra: {'public': public},
    headers: idempotencyKey == null
        ? null
        : {'Idempotency-Key': idempotencyKey},
  );

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.get<Object?>(
      path,
      queryParameters: queryParameters,
      options: _options(public: public),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
  }) => _sendMutation(
    () => _dio.post<Object?>(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameters,
      options: _options(public: public, idempotencyKey: idempotencyKey),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => _sendMutation(
    () => _dio.put<Object?>(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameters,
      options: _options(public: false),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => _sendMutation(
    () => _dio.patch<Object?>(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameters,
      options: _options(public: false),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => _sendMutation(
    () => _dio.delete<Object?>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: _options(public: false),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async {
    await _requireOnline();
    final file = File(filePath);
    final length = await file.length();
    // A bare Dio: no API base URL and none of the app
    // interceptors, so no Authorization/Accept-Language header
    // reaches the storage host and the signed headers stay
    // exactly as presigned (plus the exact Content-Length).
    final bare = Dio();
    try {
      await bare.put<Object?>(
        url,
        data: file.openRead(),
        options: Options(
          headers: {...headers, Headers.contentLengthHeader: length},
          responseType: ResponseType.plain,
        ),
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    } finally {
      bare.close();
    }
  }

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final form = FormData.fromMap({
      ...?fields,
      fieldName: await MultipartFile.fromFile(filePath),
    });
    return _sendMutation(
      () => _dio.post<Object?>(
        path,
        data: form,
        options: _options(public: false),
        onSendProgress: onProgress,
        cancelToken: cancelToken,
      ),
    );
  }

  Object? _body(Object? data, bool isFormData) {
    if (!isFormData || data == null) return data;
    if (data is Map<String, dynamic>) return FormData.fromMap(data);
    return data;
  }

  Future<Object?> _sendMutation(
    Future<Response<Object?>> Function() request,
  ) async {
    await _requireOnline();
    return _send(request);
  }

  Future<Object?> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
