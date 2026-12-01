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
  ];
}
