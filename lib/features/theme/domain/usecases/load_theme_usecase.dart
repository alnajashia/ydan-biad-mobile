import 'package:dahah/features/theme/domain/entities/theme_entity.dart';
import 'package:dahah/features/theme/domain/repositories/theme_repository.dart';

class LoadThemeUseCase {
  final ThemeRepository repository;

  LoadThemeUseCase(this.repository);

  Future<ThemeEntity> call() async {
    return await repository.loadTheme();
  }
}
