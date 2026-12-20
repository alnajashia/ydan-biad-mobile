import 'package:dio/dio.dart';

/// Transport contract used by every remote data source.
/// Implementations throw typed `AppException`s — never raw Dio errors.
abstract interface class ApiClient {
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  });

  /// [idempotencyKey] is sent as the `Idempotency-Key` header on
  /// creation POSTs: one UUID per form submission, reused only
  /// when retrying that same submission.
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
  });

  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  });

  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  });

  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  });

  /// PUTs the raw bytes of [filePath] to an absolute presigned
  /// [url] (direct-to-R2 identity upload, INT-003) with exactly
  /// the [headers] the presign response returned. This bypasses
  /// the API base URL and every interceptor — no Authorization
  /// or Accept-Language header may leak to the storage host, and
  /// the signed Content-Type/Content-Length must match the
  /// presign request.
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  });

  /// Multipart upload (identity images, attachments) with progress.
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  });
}
