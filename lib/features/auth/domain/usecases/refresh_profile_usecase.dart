import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Re-reads the signed-in profile from the server — the
/// pending-activation unlock path (on resume / notifications).
class RefreshProfileUseCase implements UseCase<AppUser?, NoParams> {
  const RefreshProfileUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<AppUser?>> call(NoParams params) =>
      _repository.refreshCurrentUser();
}
