import 'package:dahah/core/params/params.dart';
import 'package:dahah/features/theme/domain/entities/theme_entity.dart';
import 'package:dahah/features/theme/domain/repositories/theme_repository.dart';

class UpdateCustomThemeUseCase {
  final ThemeRepository repository;

  UpdateCustomThemeUseCase(this.repository);

  Future<ThemeEntity> call({required UpdateCustomThemeParam param}) async {
    return await repository.updateCustomTheme(param: param);
  }
}
