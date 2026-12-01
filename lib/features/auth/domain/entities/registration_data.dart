import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

/// Everything the multi-step registration flow collects, in the
/// order of Ahmed's screens: account → phone code → identity →
/// address. The identity/account fields map 1:1 onto the backend
/// `RegisterRequest`; the address fields are part of his design
/// but are NOT in the backend contract yet, so they travel with
/// the form locally and are simply not sent (see the remote data
/// source) until the backend accepts them.
class RegistrationData extends Equatable {
  const RegistrationData({
    this.fullName = '',
    this.phone = '',
    this.password = '',
    this.gender,
    this.identityType,
    this.identityNumber = '',
    this.identityExpiryDate,
    this.identityFrontImagePath,
    this.identityBackImagePath,
    this.city = '',
    this.district = '',
    this.addressLine = '',
  });

  final String fullName;
  final String phone;
  final String password;
  final Gender? gender;
  final IdentityType? identityType;
  final String identityNumber;

  /// `yyyy-MM-dd`, as the backend's `date` rule expects.
  final String? identityExpiryDate;
  final String? identityFrontImagePath;
  final String? identityBackImagePath;

  // His address step — local only for now (not in RegisterRequest).
  final String city;
  final String district;
  final String addressLine;

  RegistrationData copyWith({
    String? fullName,
    String? phone,
    String? password,
    Gender? gender,
    IdentityType? identityType,
    String? identityNumber,
    String? identityExpiryDate,
    String? identityFrontImagePath,
    String? identityBackImagePath,
    String? city,
    String? district,
    String? addressLine,
  }) => RegistrationData(
    fullName: fullName ?? this.fullName,
    phone: phone ?? this.phone,
    password: password ?? this.password,
    gender: gender ?? this.gender,
    identityType: identityType ?? this.identityType,
    identityNumber: identityNumber ?? this.identityNumber,
    identityExpiryDate: identityExpiryDate ?? this.identityExpiryDate,
    identityFrontImagePath:
        identityFrontImagePath ?? this.identityFrontImagePath,
    identityBackImagePath: identityBackImagePath ?? this.identityBackImagePath,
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
    identityType,
    identityNumber,
    identityExpiryDate,
    identityFrontImagePath,
    identityBackImagePath,
    city,
    district,
    addressLine,
  ];
}
