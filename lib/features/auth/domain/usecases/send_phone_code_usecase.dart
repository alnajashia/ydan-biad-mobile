import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/phone_verification.dart';
import '../repositories/auth_repository.dart';

class SendPhoneCodeUseCase
    implements UseCase<PhoneCodeSent, String> {
  const SendPhoneCodeUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<PhoneCodeSent>> call(String phone) =>
      _repository.sendPhoneCode(phone);
}
