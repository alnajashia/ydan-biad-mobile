import 'package:dahah/core/params/params.dart';
import 'package:dahah/features/theme/domain/repositories/theme_repository.dart';

class SetThemeUseCase {
  final ThemeRepository repository;

  SetThemeUseCase(this.repository);

  void call({required ThemeEntityParam param}) {
    return  repository.setTheme(param: param);
  }
}
