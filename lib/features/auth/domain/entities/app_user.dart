import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

/// The signed-in user, mirroring the backend's `UserResource`
/// (no `customer` payload — the backend composes that in its own
/// application layer, and so does this app when it needs it).
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.phone,
    this.gender,
    this.status,
    this.role,
    this.identityType,
    this.identityNumber,
    this.identityExpiryDate,
    this.accountVerifiedAt,
    this.termsAcceptedAt,
    this.cityId,
    this.districtId,
  });

  final int id;
  final String fullName;
  final String phone;
  final Gender? gender;
  final UserStatus? status;
  final UserRole? role;
  final IdentityType? identityType;
  final String? identityNumber;
  final String? identityExpiryDate;
  final String? accountVerifiedAt;

  /// When the customer agreed to the terms and conditions
  /// (`terms_accepted_at`). Null = never agreed: after login
  /// (and on app start for a saved session) the terms popup
  /// blocks entry until he agrees or logs out.
  final String? termsAcceptedAt;
  final int? cityId;
  final int? districtId;

  /// Registered but not yet activated by the admin: the shell
  /// opens with everything disabled except notifications, the
  /// account-edit request and the saved saved address.
  bool get isPendingActivation => status?.isPendingActivation ?? false;

  bool get isActivated => status?.isActive ?? false;

  bool get hasAcceptedTerms =>
      termsAcceptedAt != null && termsAcceptedAt!.trim().isNotEmpty;

  AppUser copyWith({String? termsAcceptedAt}) => AppUser(
    id: id,
    fullName: fullName,
    phone: phone,
    gender: gender,
    status: status,
    role: role,
    identityType: identityType,
    identityNumber: identityNumber,
    identityExpiryDate: identityExpiryDate,
    accountVerifiedAt: accountVerifiedAt,
    termsAcceptedAt: termsAcceptedAt ?? this.termsAcceptedAt,
    cityId: cityId,
    districtId: districtId,
  );

  /// First letter of the name, for avatar placeholders.
  String get initial => fullName.trim().isEmpty ? '؟' : fullName.trim()[0];

  @override
  List<Object?> get props => [
    id,
    fullName,
    phone,
    gender,
    status,
    role,
    identityType,
    identityNumber,
    identityExpiryDate,
    accountVerifiedAt,
    termsAcceptedAt,
    cityId,
    districtId,
  ];
}
