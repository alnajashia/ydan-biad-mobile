/// Parsed form of a Laravel error response:
///
/// ```json
/// { "message": "The given data was invalid.",
///   "errors": { "phone": ["The phone field is required."] } }
/// ```
class ErrorModel {
  const ErrorModel({
    required this.statusCode,
    required this.message,
    this.fieldErrors = const {},
    this.retryAfterSeconds,
    this.directUpload,
    this.code,
  });

  final int statusCode;
  final String message;

  /// Field name -> validation messages (Laravel 422 responses).
  final Map<String, List<String>> fieldErrors;

  /// `retry_after_seconds` from a 422 resend-cooldown response
  /// (POST /auth/phone/send-code) or a 429 rate-limit response
  /// (body field, falling back to the `Retry-After` header).
  final int? retryAfterSeconds;

  /// `direct_upload` flag from a presign response body. The
  /// backend answers `false` with HTTP 400 when its uploads disk
  /// is not R2/S3 — the one signal that registration may fall
  /// back to multipart FormData (INT-003). Null when absent.
  final bool? directUpload;

  /// Stable machine code for a known refusal (e.g.
  /// `phone_already_registered`, `phone_code_expired`), when the
  /// backend sent one. The failure mapper turns it into the exact
  /// plain-language reason, so a known case is never flattened
  /// into a generic server error.
  final String? code;

  factory ErrorModel.fromResponse(int statusCode, Object? data, {Map<String, List<String>>? headers}) {
    if (data is Map<String, dynamic>) {
      final errors = <String, List<String>>{};
      final rawErrors = data['errors'];
      if (rawErrors is Map) {
        rawErrors.forEach((key, value) {
          if (value is List) {
            errors[key.toString()] = value.map((e) => e.toString()).toList();
          } else if (value != null) {
            errors[key.toString()] = [value.toString()];
          }
        });
      }
      return ErrorModel(
        statusCode: statusCode,
        message: data['message']?.toString() ?? '',
        fieldErrors: errors,
        retryAfterSeconds: (data['retry_after_seconds'] as num?)?.toInt() ?? _retryAfterHeader(headers),
        directUpload: data['direct_upload'] is bool
            ? data['direct_upload'] as bool
            : null,
        code: data['code']?.toString() ??
            (data['error'] is Map
                ? (data['error'] as Map)['code']?.toString()
                : null),
      );
    }
    return ErrorModel(
      statusCode: statusCode,
      message: data?.toString() ?? '',
      retryAfterSeconds: _retryAfterHeader(headers),
    );
  }

  /// Seconds from a `Retry-After` header, when the body carried
  /// no `retry_after_seconds` (plain framework throttles).
  static int? _retryAfterHeader(Map<String, List<String>>? headers) {
    if (headers == null) return null;
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'retry-after' &&
          entry.value.isNotEmpty) {
        return int.tryParse(entry.value.first.trim());
      }
    }
    return null;
  }

  /// First validation message for [field], if any.
  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  bool get hasFieldErrors => fieldErrors.isNotEmpty;

  @override
  String toString() => 'ErrorModel($statusCode, $message)';
}
