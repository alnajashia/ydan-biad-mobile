import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

/// Everything the multi-step registration flow collects, in the
/// order of Ahmed's screens: account → phone code → identity →
/// address. The identity/account fields map 1:1 onto the backend
/// `RegisterRequest`; the address is sent normalized
/// (`city_id`/`district_id` + `residence_address`, stored in
/// `current_address`) with the legacy free-text fields alongside.
class RegistrationData extends Equatable {
  const RegistrationData({
    this.fullName = '',
    this.phone = '',
    this.password = '',
    this.gender,
    this.phoneVerificationToken,
    this.identityType,
    this.identityNumber = '',
    this.identityExpiryDate,
    this.identityFrontImagePath,
    this.identityBackImagePath,
    this.cityId,
    this.districtId,
    this.residenceAddress = '',
    this.city = '',
    this.district = '',
    this.addressLine = '',
  });

  final String fullName;
  final String phone;
  final String password;
  final Gender? gender;

  /// From `POST /auth/phone/verify` — `POST /register` requires it.
  final String? phoneVerificationToken;

  final IdentityType? identityType;
  final String identityNumber;

  /// `yyyy-MM-dd`, as the backend's `date` rule expects.
  final String? identityExpiryDate;
  final String? identityFrontImagePath;
  final String? identityBackImagePath;

  /// Normalized address (Phase 8): the district must belong to
  /// the city; `residenceAddress` is the `current_address` value.
  final int? cityId;
  final int? districtId;
  final String residenceAddress;

  // Legacy free-text address, kept for compatibility.
  final String city;
  final String district;
  final String addressLine;

  RegistrationData copyWith({
    String? fullName,
    String? phone,
    String? password,
    Gender? gender,
    String? phoneVerificationToken,
    IdentityType? identityType,
    String? identityNumber,
    String? identityExpiryDate,
    String? identityFrontImagePath,
    String? identityBackImagePath,
    int? cityId,
    int? districtId,
    String? residenceAddress,
    String? city,
    String? district,
    String? addressLine,
  }) => RegistrationData(
    fullName: fullName ?? this.fullName,
    phone: phone ?? this.phone,
    password: password ?? this.password,
    gender: gender ?? this.gender,
    phoneVerificationToken:
        phoneVerificationToken ?? this.phoneVerificationToken,
    identityType: identityType ?? this.identityType,
    identityNumber: identityNumber ?? this.identityNumber,
    identityExpiryDate: identityExpiryDate ?? this.identityExpiryDate,
    identityFrontImagePath:
        identityFrontImagePath ?? this.identityFrontImagePath,
    identityBackImagePath: identityBackImagePath ?? this.identityBackImagePath,
    cityId: cityId ?? this.cityId,
    districtId: districtId ?? this.districtId,
    residenceAddress: residenceAddress ?? this.residenceAddress,
    city: city ?? this.city,
    district: district ?? this.district,
    addressLine: addressLine ?? this.addressLine,
  );

  @override
  List<Object?> get props => [
    fullName,
    phone,
    password,
    gender,
    phoneVerificationToken,
    identityType,
    identityNumber,
    identityExpiryDate,
    identityFrontImagePath,
    identityBackImagePath,
    cityId,
    districtId,
    residenceAddress,
    city,
    district,
    addressLine,
  ];
}
