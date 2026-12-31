import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Agrees to the terms and conditions
/// (POST /auth/terms/accept) — the only way past the terms
/// popup into the app, short of logging out.
class AcceptTermsUseCase implements UseCase<AppUser, NoParams> {
  const AcceptTermsUseCase(this._repository);
  final TermsRepository _repository;

  @override
  Future<Result<AppUser>> call(NoParams params) => _repository.acceptTerms();
}
