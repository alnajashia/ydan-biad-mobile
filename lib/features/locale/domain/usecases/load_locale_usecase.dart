import 'package:flutter/material.dart';

import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/locale_repository.dart';

class LoadLocaleUseCase implements UseCase<Locale, NoParams> {
  const LoadLocaleUseCase(this._repository);
  final LocaleRepository _repository;

  @override
  Future<Result<Locale>> call(NoParams params) async =>
      Success(await _repository.load());
}
