import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/registration_data.dart';
import '../../domain/usecases/register_usecase.dart';

part 'register_state.dart';

/// Carries the registration form across Ahmed's steps
/// (account → phone code → identity → address) and submits it
/// once at the end, exactly as the backend contract expects.
class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._register) : super(const RegisterState());

  final RegisterUseCase _register;

  void update(RegistrationData data) => emit(state.copyWith(data: data));

  Future<void> submit() async {
    if (state.submission == RegisterSubmission.submitting) return;
    emit(
      state.copyWith(
        submission: RegisterSubmission.submitting,
        fieldErrors: const {},
        retryAfterSeconds: 0,
      ),
    );
    final result = await _register(state.data);
    result.fold(
      (failure) => emit(
        state.copyWith(
          submission: RegisterSubmission.failure,
          error: failure.message,
          fieldErrors: failure.fieldErrors,
          retryAfterSeconds: failure.retryAfterSeconds ?? 0,
        ),
      ),
      (user) => emit(
        state.copyWith(
          submission: RegisterSubmission.success,
          createdUser: user,
        ),
      ),
    );
  }

  void resetSubmission() =>
      emit(state.copyWith(submission: RegisterSubmission.idle));
}
