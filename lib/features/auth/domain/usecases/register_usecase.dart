import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../entities/registration_data.dart';
import '../repositories/auth_repository.dart';

/// Submits the collected registration (POST /register, multipart).
class RegisterUseCase implements UseCase<AppUser, RegistrationData> {
  const RegisterUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<AppUser>> call(RegistrationData params) =>
      _repository.register(params);
}
