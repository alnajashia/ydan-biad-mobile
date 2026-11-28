import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/register_form.dart';
import 'register_state.dart';

/// UI state for the register screen: password visibility, gender
/// selection (the design uses checkboxes, but the backend enum is a
/// single value — selecting one clears the other), and terms consent.
class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit() : super(const RegisterState());

  void togglePasswordVisibility() =>
      emit(state.copyWith(obscurePassword: !state.obscurePassword));

  void selectGender(Gender gender) =>
      emit(state.copyWith(gender: gender, clearGenderError: true));

  void setTermsAccepted(bool value) =>
      emit(state.copyWith(termsAccepted: value, clearTermsError: !value));

  /// Validates the selections the Form fields cannot validate
  /// themselves. Returns the collected data when everything is valid,
  /// or null after recording the visible errors.
  RegisterForm? validateSelections({
    required String fullName,
    required String normalizedPhone,
    required String password,
  }) {
    final genderError = state.gender == null ? 'اختر الجنس' : null;
    final termsError = state.termsAccepted
        ? null
        : 'يجب الموافقة على الشروط أولاً';
    if (genderError != null || termsError != null) {
      emit(
        state.copyWith(
          genderError: genderError,
          clearGenderError: genderError == null,
          termsError: termsError,
          clearTermsError: termsError == null,
        ),
      );
      return null;
    }
    return RegisterForm(
      fullName: fullName,
      phone: normalizedPhone,
      password: password,
      gender: state.gender!,
    );
  }
}
