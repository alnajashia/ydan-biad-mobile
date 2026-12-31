import 'dart:io';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/api_keys.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/idempotency.dart';
import '../../../../core/network/auth_session.dart';
import '../../../../core/utils/app_validators.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/phone_verification.dart';
import '../../domain/entities/registration_data.dart';
import '../models/user_model.dart';

/// Talks to the Laravel auth endpoints through the core [ApiClient].
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);
  final ApiClient _client;

  /// `Idempotency-Key` for the register submission: reused only
  /// when retrying the same registration, never after success.
  final SubmissionIdempotency _idempotency = SubmissionIdempotency();

  /// POST /login → flat `{user, access_token, refresh_token, ...}`.
  Future<AuthSession> login({
    required String phone,
    required String password,
  }) async {
    final response = await _client.post(
      ApiEndpoints.login,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
        UserKeys.password: password,
      },
    );
    return AuthSession.fromJson(_asMap(response));
  }

  /// POST /auth/phone/send-code → `{retry_after_seconds,
  /// expires_in_seconds}`. The code itself is never returned.
  Future<PhoneCodeSent> sendPhoneCode(String phone) async {
    final response = await _client.post(
      ApiEndpoints.sendPhoneCode,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
      },
    );
    return PhoneCodeSent.fromJson(_asMap(response));
  }

  /// POST /auth/phone/verify → `{verification_token,
  /// expires_in_seconds}`. Wrong/expired/locked codes surface as
  /// [ValidationException] with the backend's 422 message.
  Future<PhoneVerificationToken> verifyPhoneCode({
    required String phone,
    required String code,
  }) async {
    final response = await _client.post(
      ApiEndpoints.verifyPhoneCode,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
        'code': code.trim(),
      },
    );
    return PhoneVerificationToken.fromJson(_asMap(response));
  }

  /// POST /register with the phone-verification token + the
  /// normalized address (`city_id`/`district_id` must match;
  /// `residence_address` is stored in the customer's
  /// `current_address`). IDs only — no city/district name
  /// strings are sent.
  ///
  /// Identity images go DIRECTLY to Cloudflare R2 (INT-003):
  /// for each image, POST /uploads/presign-registration
  /// `{phone, phone_verification_token, content_type,
  /// file_size}`, PUT the raw bytes to the returned presigned
  /// `upload_url` with its `headers`, then submit only the
  /// returned `path` strings as `identity_front_image` /
  /// `identity_back_image` in the JSON register body — image
  /// bytes never pass through the backend. The multipart
  /// FormData body is the fallback whenever the direct path
  /// cannot complete: the backend's `direct_upload: false`
  /// signal, a malformed presign body, a presign 5xx/network
  /// failure, or ANY failure of the direct PUT to storage
  /// (refused signature, unreachable host, timeout — the PUT
  /// never touches the backend, so its failure must not kill
  /// registration with a generic error). Only a named refusal
  /// the user must act on propagates: unverified phone,
  /// oversized/unsupported image, or a rate limit.
  Future<AppUser> register(RegistrationData data) async {
    final phone =
        AppValidators.normalizeYemeniPhone(data.phone) ?? data.phone.trim();
    final payload = <String, dynamic>{
      UserKeys.fullName: data.fullName.trim(),
      UserKeys.phone: phone,
      UserKeys.password: data.password,
      UserKeys.passwordConfirmation: data.password,
      UserKeys.gender: data.gender?.value,
      UserKeys.identityType: data.identityType?.value,
      UserKeys.identityNumber: data.identityNumber.trim(),
      UserKeys.identityExpiryDate: data.identityExpiryDate,
      // The register screen's checkbox is the agreement: the
      // account is created already having accepted the terms,
      // so no terms popup after the automatic sign-in.
      'terms': true,
      'phone_verification_token': data.phoneVerificationToken,
    };
    if (data.cityId != null) payload['city_id'] = data.cityId;
    if (data.districtId != null) payload['district_id'] = data.districtId;
    if (data.residenceAddress.trim().isNotEmpty) {
      payload['residence_address'] = data.residenceAddress.trim();
    }
    if (data.addressLine.trim().isNotEmpty) {
      payload[CustomerKeys.currentAddress] = data.addressLine.trim();
    }

    // Fingerprint from the scalar fields + image paths (the
    // uploaded objects / MultipartFiles are rebuilt per attempt,
    // so the same registration retry reuses its key either way).
    final fingerprint = <String, dynamic>{
      ...payload,
      UserKeys.identityFrontImage: data.identityFrontImagePath,
      UserKeys.identityBackImage: data.identityBackImagePath,
    };
    final idempotencyKey = _idempotency.keyFor('register', fingerprint);

    Object body;
    try {
      final frontPath = await _uploadIdentityImageDirect(
        data.identityFrontImagePath!,
        phone: phone,
        phoneVerificationToken: data.phoneVerificationToken,
      );
      final backPath = await _uploadIdentityImageDirect(
        data.identityBackImagePath!,
        phone: phone,
        phoneVerificationToken: data.phoneVerificationToken,
      );
      body = <String, dynamic>{
        ...payload,
        UserKeys.identityFrontImage: frontPath,
        UserKeys.identityBackImage: backPath,
      };
    } on _DirectUploadUnavailable {
      body = FormData.fromMap(<String, dynamic>{
        ...payload,
        UserKeys.identityFrontImage: await MultipartFile.fromFile(
          data.identityFrontImagePath!,
        ),
        UserKeys.identityBackImage: await MultipartFile.fromFile(
          data.identityBackImagePath!,
        ),
      });
    }

    final response = await _client.post(
      ApiEndpoints.register,
      public: true,
      data: body,
      idempotencyKey: idempotencyKey,
    );
    _idempotency.complete('register');
    final map = _asMap(response);
    final user = map[AuthKeys.user];
    if (user is! Map) {
      throw ServerException(
        const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
      );
    }
    return UserModel.fromJson(Map<String, dynamic>.from(user));
  }

  /// Presigns + PUTs one identity image straight to R2 and
  /// returns the object `path` to submit to /register.
  /// Throws [_DirectUploadUnavailable] when the direct path
  /// cannot complete (see [register]); a named refusal the
  /// user must act on (bad token, oversized image, rate
  /// limit) propagates as-is.
  Future<String> _uploadIdentityImageDirect(
    String filePath, {
    required String phone,
    required String? phoneVerificationToken,
  }) async {
    final file = File(filePath);
    final fileSize = await file.length();
    final Object? response;
    try {
      response = await _client.post(
        ApiEndpoints.presignRegistrationUpload,
        public: true,
        data: {
          UserKeys.phone: phone,
          'phone_verification_token': phoneVerificationToken,
          'content_type': _identityContentType(filePath),
          'file_size': fileSize,
        },
      );
    } on ServerException catch (e) {
      // The backend sends `direct_upload: false` with HTTP 400
      // when UPLOADS_DISK is not r2/s3 — the sole FormData
      // fallback signal.
      if (e.errorModel.directUpload == false) {
        throw const _DirectUploadUnavailable();
      }
      if (e.errorModel.fieldErrors.containsKey('file_size')) {
        throw ServerException(
          const ErrorModel(
            statusCode: 422,
            message: 'صورة الهوية كبيرة جداً، اختر صورة أصغر وحاول مجدداً.',
          ),
        );
      }
      // A presign 5xx is a storage/config failure, not the
      // user's fault: fall back to uploading through the
      // backend. Named 4xx refusals (unverified phone, rate
      // limit) still propagate with their specific message.
      if (e.statusCode >= 500) {
        throw const _DirectUploadUnavailable();
      }
      rethrow;
    } on NoInternetException {
      throw const _DirectUploadUnavailable();
    } on RequestTimeoutException {
      throw const _DirectUploadUnavailable();
    }
    final map = _asMap(response);
    if (map['direct_upload'] == false) {
      throw const _DirectUploadUnavailable();
    }
    final uploadUrl = map['upload_url'];
    final path = map['path'];
    if (map['direct_upload'] != true ||
        uploadUrl is! String ||
        uploadUrl.isEmpty ||
        path is! String ||
        path.isEmpty) {
      // Malformed presign body: never a generic dead end —
      // upload through the backend instead.
      throw const _DirectUploadUnavailable();
    }
    final rawHeaders = map['headers'];
    final headers = <String, String>{
      if (rawHeaders is Map)
        for (final e in rawHeaders.entries)
          e.key.toString(): e.value.toString(),
    };
    try {
      await _client.putFileToPresignedUrl(
        uploadUrl,
        filePath: filePath,
        headers: headers,
      );
    } on AppException {
      // Storage refused/unreachable/timed out on the direct
      // PUT (its XML/403 body must never reach the user, and
      // the backend never saw this request): fall back to
      // uploading both images through the backend. If that
      // also fails, its specific Arabic error is shown.
      throw const _DirectUploadUnavailable();
    }
    return path;
  }

  /// The backend presigns only jpeg/png/webp identity images.
  String _identityContentType(String filePath) {
    final name = filePath.split(RegExp(r'[/\\]')).last.toLowerCase();
    if (name.endsWith('.jpg') || name.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    throw ServerException(
      const ErrorModel(
        statusCode: 0,
        message: 'صيغة صورة الهوية غير مدعومة، اختر صورة JPG أو PNG.',
      ),
    );
  }

  /// POST /auth/forgot-password {phone} → `{message}`. Public:
  /// the backend stores a reset code and texts it by SMS.
  Future<String?> forgotPassword({required String phone}) async {
    final response = await _client.post(
      ApiEndpoints.forgotPassword,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
      },
    );
    return _messageOf(response);
  }

  /// POST /auth/reset-password {phone, code, new_password,
  /// new_password_confirmation} → `{message}`. Public; a wrong or
  /// expired code surfaces as a validation failure with the
  /// backend's field errors.
  Future<String?> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async {
    final response = await _client.post(
      ApiEndpoints.resetPassword,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
        UserKeys.code: code.trim(),
        UserKeys.newPassword: password,
        UserKeys.newPasswordConfirmation: password,
      },
    );
    return _messageOf(response);
  }

  /// POST /me/password {current_password, new_password,
  /// new_password_confirmation} → `{message}`. Authenticated; a wrong
  /// current password surfaces as a field error on
  /// `current_password`.
  Future<String?> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    final response = await _client.post(
      ApiEndpoints.changePassword,
      data: {
        UserKeys.currentPassword: currentPassword,
        UserKeys.newPassword: password,
        UserKeys.newPasswordConfirmation: password,
      },
    );
    return _messageOf(response);
  }

  /// The backend's display message, when the response carries one.
  String? _messageOf(Object? response) {
    if (response is Map) {
      final message = response[AuthKeys.message];
      if (message is String && message.trim().isNotEmpty) return message;
    }
    return null;
  }

  /// POST /logout — revokes the current token server-side.
  Future<void> logout() async {
    await _client.post(ApiEndpoints.logout);
  }

  /// GET /me → `{user: UserResource}`. This is the app-start
  /// session check: it carries `terms_accepted_at`, so a saved
  /// session that never agreed meets the terms popup instead
  /// of the shell. (`data`/flat shapes are tolerated too.)
  Future<AppUser> currentUser() async {
    final response = await _client.get(ApiEndpoints.me);
    return _userFrom(response);
  }

  /// POST /auth/terms/accept — records the agreement for the
  /// signed-in customer. Returns the updated user when the
  /// response carries one, else the acceptance timestamp (the
  /// caller stamps it onto the cached user); null timestamp
  /// with a 2xx still means accepted, stamped locally.
  Future<(AppUser?, String?)> acceptTerms() async {
    final response = await _client.post(ApiEndpoints.acceptTerms);
    if (response is! Map) return (null, null);
    final map = _asMap(response);
    final inner = map[AuthKeys.user] ?? map['data'];
    if (inner is Map && inner.containsKey(UserKeys.id)) {
      final user = UserModel.fromJson(Map<String, dynamic>.from(inner));
      return (user, user.termsAcceptedAt);
    }
    final stamp =
        map[UserKeys.termsAcceptedAt]?.toString() ??
        (inner is Map ? inner[UserKeys.termsAcceptedAt]?.toString() : null);
    return (null, stamp);
  }

  AppUser _userFrom(Object? response) {
    final map = _asMap(response);
    final inner = map[AuthKeys.user] ?? map['data'];
    final userJson = inner is Map ? inner : map;
    return UserModel.fromJson(Map<String, dynamic>.from(userJson));
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }
}

/// Internal signal: the backend answered `direct_upload:
/// false`, so registration falls back to multipart FormData.
/// Never escapes [AuthRemoteDataSource.register].
class _DirectUploadUnavailable implements Exception {
  const _DirectUploadUnavailable();
}
