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
  });

  final int statusCode;
  final String message;

  /// Field name -> validation messages (Laravel 422 responses).
  final Map<String, List<String>> fieldErrors;

  /// `retry_after_seconds` from a 422 resend-cooldown response
  /// (POST /auth/phone/send-code within 15 minutes).
  final int? retryAfterSeconds;

  /// `direct_upload` flag from a presign response body. The
  /// backend answers `false` with HTTP 400 when its uploads disk
  /// is not R2/S3 — the one signal that registration may fall
  /// back to multipart FormData (INT-003). Null when absent.
  final bool? directUpload;

  factory ErrorModel.fromResponse(int statusCode, Object? data) {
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
        retryAfterSeconds: (data['retry_after_seconds'] as num?)?.toInt(),
        directUpload: data['direct_upload'] is bool
            ? data['direct_upload'] as bool
            : null,
      );
    }
    return ErrorModel(statusCode: statusCode, message: data?.toString() ?? '');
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
