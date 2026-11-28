import 'package:dahah/core/params/params.dart';
import 'package:dahah/features/theme/domain/entities/theme_entity.dart';

abstract class ThemeRepository {
  Future<ThemeEntity> loadTheme();

  void setTheme({required ThemeEntityParam param});

  Future<ThemeEntity> updateCustomTheme({
    required UpdateCustomThemeParam param,
  });
}
