import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/phone_verification.dart';
import '../repositories/auth_repository.dart';

class VerifyPhoneCodeParams {
  const VerifyPhoneCodeParams({required this.phone, required this.code});

  final String phone;
  final String code;
}

class VerifyPhoneCodeUseCase
    implements UseCase<PhoneVerificationToken, VerifyPhoneCodeParams> {
  const VerifyPhoneCodeUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<PhoneVerificationToken>> call(
    VerifyPhoneCodeParams params,
  ) => _repository.verifyPhoneCode(
    phone: params.phone,
    code: params.code,
  );
}
