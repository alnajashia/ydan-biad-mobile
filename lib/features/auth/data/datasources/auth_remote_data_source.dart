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

  /// POST /register → multipart with identity images + the
  /// phone-verification token + the normalized address
  /// (`city_id`/`district_id` must match; `residence_address`
  /// is stored in the customer's `current_address`). IDs only —
  /// no city/district name strings are sent.
  Future<AppUser> register(RegistrationData data) async {
    final payload = <String, dynamic>{
      UserKeys.fullName: data.fullName.trim(),
      UserKeys.phone:
          AppValidators.normalizeYemeniPhone(data.phone) ?? data.phone.trim(),
      UserKeys.password: data.password,
      UserKeys.passwordConfirmation: data.password,
      UserKeys.gender: data.gender?.value,
      UserKeys.identityType: data.identityType?.value,
      UserKeys.identityNumber: data.identityNumber.trim(),
      UserKeys.identityExpiryDate: data.identityExpiryDate,
      UserKeys.identityFrontImage: await MultipartFile.fromFile(
        data.identityFrontImagePath!,
      ),
      UserKeys.identityBackImage: await MultipartFile.fromFile(
        data.identityBackImagePath!,
      ),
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
    // MultipartFile objects themselves are rebuilt per attempt).
    final fingerprint = {
      for (final e in payload.entries)
        e.key: e.value is MultipartFile
            ? (e.value as MultipartFile).filename
            : e.value,
    };
    final response = await _client.post(
      ApiEndpoints.register,
      public: true,
      data: FormData.fromMap(payload),
      idempotencyKey: _idempotency.keyFor('register', fingerprint),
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

  /// GET /user → `UserResource`.
  Future<AppUser> currentUser() async {
    final response = await _client.get(ApiEndpoints.currentUser);
    final map = _asMap(response);
    final data = map['data'];
    final userJson = data is Map ? data : map;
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
