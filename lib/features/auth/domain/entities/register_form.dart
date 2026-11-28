import '../../../../core/constants/api_keys.dart';
import '../../../../core/constants/app_enums.dart';

/// The data collected by the register screen, keyed exactly like the
/// backend's RegisterRequest. The API additionally requires identity
/// fields (identity_type, identity_number, identity images and expiry
/// date) which this design does not collect yet.
class RegisterForm {
  const RegisterForm({
    required this.fullName,
    required this.phone,
    required this.password,
    required this.gender,
  });

  final String fullName;

  /// Canonical 9-digit Yemeni number (already normalized).
  final String phone;
  final String password;
  final Gender gender;

  Map<String, dynamic> toJson() => {
    UserKeys.fullName: fullName,
    UserKeys.phone: phone,
    UserKeys.password: password,
    UserKeys.gender: gender.value,
  };
}
