import 'package:flutter/material.dart';

import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/locale_repository.dart';

class SaveLocaleUseCase implements UseCase<void, Locale> {
  const SaveLocaleUseCase(this._repository);
  final LocaleRepository _repository;

  @override
  Future<Result<void>> call(Locale params) async {
    await _repository.save(params);
    return const Success(null);
  }
}
