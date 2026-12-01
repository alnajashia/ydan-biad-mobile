part of 'register_cubit.dart';

enum RegisterSubmission { idle, submitting, success, failure }

class RegisterState extends Equatable {
  const RegisterState({
    this.data = const RegistrationData(),
    this.submission = RegisterSubmission.idle,
    this.error,
    this.fieldErrors = const {},
    this.createdUser,
  });

  final RegistrationData data;
  final RegisterSubmission submission;
  final String? error;
  final Map<String, List<String>> fieldErrors;
  final AppUser? createdUser;

  String? errorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  RegisterState copyWith({
    RegistrationData? data,
    RegisterSubmission? submission,
    String? error,
    Map<String, List<String>>? fieldErrors,
    AppUser? createdUser,
  }) => RegisterState(
    data: data ?? this.data,
    submission: submission ?? this.submission,
    error: error,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    createdUser: createdUser ?? this.createdUser,
  );

  @override
  List<Object?> get props => [
    data,
    submission,
    error,
    fieldErrors,
    createdUser,
  ];
}
