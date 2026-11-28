import 'package:dahah/core/params/params.dart';
import 'package:dahah/features/theme/core/app_themes.dart';
import 'package:dahah/features/theme/data/datasources/theme_local_data_source.dart';
import 'package:dahah/features/theme/data/models/theme_model.dart';
import 'package:dahah/features/theme/domain/entities/theme_entity.dart';
import 'package:dahah/features/theme/domain/repositories/theme_repository.dart';

class ThemeRepositoryImpl implements ThemeRepository {
  final ThemeLocalDataSource localDataSource;

  ThemeRepositoryImpl(this.localDataSource);

  @override
  Future<ThemeEntity> loadTheme() async {
    try {
      return await localDataSource.getTheme();
    } catch (_) {
      final defaultTheme = AppThemes.light;
      localDataSource.cacheTheme(defaultTheme);
      return defaultTheme;
    }
  }

  @override
  void setTheme({required ThemeEntityParam param}) {
    localDataSource.cacheTheme(param.theme as ThemeModel);
  }

  @override
  Future<ThemeEntity> updateCustomTheme({
    required UpdateCustomThemeParam param,
  }) async {
    final current = await loadTheme();

    final updated = ThemeModel(
      name: "Custom",
      isDark: current.isDark,
      isSystem: false,
      contentColor: param.contentColor ?? current.contentColor,
      bgColor: param.bgColor ?? current.bgColor,
      iconColor: param.iconColor ?? current.iconColor,
      cardColor: param.cardColor ?? current.cardColor,
      primaryColor: param.primaryColor ?? current.primaryColor,
      secondaryColor: param.secondaryColor ?? current.secondaryColor,
    );

    setTheme(param: ThemeEntityParam(theme: updated));
    return updated;
  }
}
