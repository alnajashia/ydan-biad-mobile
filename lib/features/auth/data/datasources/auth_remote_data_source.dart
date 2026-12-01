import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/api_keys.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/auth_session.dart';
import '../../../../core/utils/app_validators.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/registration_data.dart';
import '../models/user_model.dart';

/// Talks to the Laravel auth endpoints through the core
/// [ApiClient]. Throws typed `AppException`s (the client already
/// maps Dio errors); the repository turns them into Failures.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._client);
  final ApiClient _client;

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

  /// POST /register → multipart with both identity images;
  /// 201 `{user, message}` and NO tokens (accounts start
  /// suspended). Only contract fields are sent — the address
  /// step's values are not in `RegisterRequest` yet.
  Future<AppUser> register(RegistrationData data) async {
    final form = FormData.fromMap({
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
    });
    final response = await _client.post(
      ApiEndpoints.register,
      public: true,
      data: form,
    );
    final map = _asMap(response);
    final user = map[AuthKeys.user];
    if (user is! Map) {
      throw ServerException(
        const ErrorModel(statusCode: 0, message: 'Malformed register response'),
      );
    }
    return UserModel.fromJson(Map<String, dynamic>.from(user));
  }

  /// POST /logout — revokes the current token server-side.
  Future<void> logout() async {
    await _client.post(ApiEndpoints.logout);
  }

  /// GET /user → `UserResource` (`{data: {...}}` or the bare
  /// resource, depending on the responder — both are accepted).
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
      const ErrorModel(statusCode: 0, message: 'Malformed server response'),
    );
  }
}
