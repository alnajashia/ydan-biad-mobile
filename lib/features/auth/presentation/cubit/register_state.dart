import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

enum RegisterStatus { initial, submitting, success, failure }

class RegisterState extends Equatable {
  const RegisterState({
    this.status = RegisterStatus.initial,
    this.obscurePassword = true,
    this.gender,
    this.termsAccepted = false,
    this.genderError,
    this.termsError,
    this.errorMessage,
  });

  final RegisterStatus status;
  final bool obscurePassword;
  final Gender? gender;
  final bool termsAccepted;
  final String? genderError;
  final String? termsError;
  final String? errorMessage;

  bool get isSubmitting => status == RegisterStatus.submitting;

  RegisterState copyWith({
    RegisterStatus? status,
    bool? obscurePassword,
    Gender? gender,
    bool? termsAccepted,
    String? genderError,
    bool clearGenderError = false,
    String? termsError,
    bool clearTermsError = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return RegisterState(
      status: status ?? this.status,
      obscurePassword: obscurePassword ?? this.obscurePassword,
      gender: gender ?? this.gender,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      genderError: clearGenderError ? null : (genderError ?? this.genderError),
      termsError: clearTermsError ? null : (termsError ?? this.termsError),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    obscurePassword,
    gender,
    termsAccepted,
    genderError,
    termsError,
    errorMessage,
  ];
}
