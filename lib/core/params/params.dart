import 'package:dahah/core/databases/api/end_points.dart';
import 'package:dahah/features/theme/domain/entities/theme_entity.dart';

class ThemeEntityParam {
  final ThemeEntity theme;
  const ThemeEntityParam({required this.theme});
}

class UpdateCustomThemeParam {
  int? contentColor;
  int? bgColor;
  int? iconColor;
  int? cardColor;
  int? primaryColor;
  int? secondaryColor;

  UpdateCustomThemeParam({
    this.bgColor,
    this.iconColor,
    this.cardColor,
    this.contentColor,
    this.primaryColor,
    this.secondaryColor,
  });
}

