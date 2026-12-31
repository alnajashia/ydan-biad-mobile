import '../../../../core/constants/api_keys.dart';
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/app_user.dart';

/// Parses the backend's `UserResource` JSON into an [AppUser].
abstract final class UserModel {
  static AppUser fromJson(Map<String, dynamic> json) {
    final customer = json[UserKeys.customer];
    final customerMap = customer is Map
        ? Map<String, dynamic>.from(customer)
        : const <String, dynamic>{};
    int? idOf(String key) =>
        (json[key] as num?)?.toInt() ?? (customerMap[key] as num?)?.toInt();
    return AppUser(
      id: (json[UserKeys.id] as num?)?.toInt() ?? 0,
      fullName: (json[UserKeys.fullName] ?? json['name'])?.toString() ?? '',
      phone: json[UserKeys.phone]?.toString() ?? '',
      gender: Gender.fromValue(json[UserKeys.gender]),
      status: UserStatus.fromValue(json[UserKeys.status]),
      role: UserRole.fromValue(json[UserKeys.role]),
      identityType: IdentityType.fromValue(json[UserKeys.identityType]),
      identityNumber: json[UserKeys.identityNumber]?.toString(),
      identityExpiryDate: json[UserKeys.identityExpiryDate]?.toString(),
      accountVerifiedAt: json[UserKeys.accountVerifiedAt]?.toString(),
      termsAcceptedAt: json[UserKeys.termsAcceptedAt]?.toString(),
      cityId: idOf('city_id'),
      districtId: idOf('district_id'),
    );
  }

  static Map<String, dynamic> toJson(AppUser user) => {
    UserKeys.id: user.id,
    UserKeys.fullName: user.fullName,
    UserKeys.phone: user.phone,
    UserKeys.gender: user.gender?.value,
    UserKeys.status: user.status?.value,
    UserKeys.role: user.role?.value,
    UserKeys.identityType: user.identityType?.value,
    UserKeys.identityNumber: user.identityNumber,
    UserKeys.identityExpiryDate: user.identityExpiryDate,
    UserKeys.accountVerifiedAt: user.accountVerifiedAt,
    UserKeys.termsAcceptedAt: user.termsAcceptedAt,
    'city_id': user.cityId,
    'district_id': user.districtId,
  };
}
