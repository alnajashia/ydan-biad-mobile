import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/auth_repository.dart';

/// Leaves guest mode (clears the remembered guest choice) so the
/// app returns to login — and stays there on the next launch.
class ExitGuestUseCase implements UseCase<void, NoParams> {
  const ExitGuestUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.exitGuestMode();
}
