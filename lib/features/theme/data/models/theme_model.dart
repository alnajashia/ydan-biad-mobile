import 'package:dahah/features/theme/core/app_themes.dart';
import 'package:flutter/material.dart';

import 'package:dahah/core/databases/api/end_points.dart';
import 'package:dahah/features/theme/domain/entities/theme_entity.dart';

class ThemeModel extends ThemeEntity {
  const ThemeModel({
    required super.name,
    required super.isDark,
    required super.contentColor,
    required super.bgColor,
    required super.cardColor,
    required super.iconColor,
    required super.primaryColor,
    required super.secondaryColor,
    super.isSystem,
  });

  factory ThemeModel.fromJson(Map<String, dynamic> json) {
    return ThemeModel(
      name: json[AppKey.name] ?? 'Custom',
      isDark: json[ThemeKey.isDark] ?? false,
      isSystem: json[ThemeKey.isSystem] ?? false,
      contentColor: json[ThemeKey.contentColor] ?? 0xFF000000,
      bgColor: json[ThemeKey.bgColor] ?? 0xFFFFFFFF,
      iconColor: json[ThemeKey.iconColor] ?? 0xFF007AFF,
      cardColor: json[ThemeKey.cardColor] ?? 0xFFF2F2F7,
      primaryColor: json['primaryColor'] ?? 0xFF0085FF,
      secondaryColor: json['secondaryColor'] ?? 0xFFE5A212,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      AppKey.name: name,
      ThemeKey.isDark: isDark,
      ThemeKey.contentColor: contentColor,
      ThemeKey.bgColor: bgColor,
      ThemeKey.cardColor: cardColor,
      ThemeKey.iconColor: iconColor,
      'primaryColor': primaryColor,
      'secondaryColor': secondaryColor,
      ThemeKey.isSystem: isSystem,
    };
  }

  ThemeModel resolve(BuildContext context) {
    if (!isSystem) return this;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark
        ? AppThemes.dark
        : AppThemes.warm;
  }

  ThemeModel copyWith({
    String? name,
    bool? isDark,
    bool? isSystem,
    int? contentColor,
    int? bgColor,
    int? iconColor,
    int? cardColor,
    int? primaryColor,
    int? secondaryColor,
  }) {
    return ThemeModel(
      name: name ?? this.name,
      isDark: isDark ?? this.isDark,
      isSystem: isSystem ?? this.isSystem,
      contentColor: contentColor ?? this.contentColor,
      bgColor: bgColor ?? this.bgColor,
      iconColor: iconColor ?? this.iconColor,
      cardColor: cardColor ?? this.cardColor,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
    );
  }
}
