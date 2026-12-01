import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/auth_repository.dart';

/// Continues without an account (the «تخطي» path).
class EnterGuestUseCase implements UseCase<void, NoParams> {
  const EnterGuestUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.enterGuestMode();
}
