import 'package:dahah/features/theme/data/models/theme_model.dart';

class AppThemes {
  static const int _secondaryColor = 0xFFFF8408;
  // final int _secondaryColor = 0xFFE5A212;
  static const ThemeModel warm = ThemeModel(
    name: 'دافى',
    isDark: false,
    contentColor: 0xFF4A3B32,
    bgColor: 0xFFFDF8F5,
    iconColor: 0xFF7F675B,
    cardColor: 0xFFFDF8F5,
    primaryColor: 0xFF0085FF,
    secondaryColor: _secondaryColor,
  );

  static const ThemeModel dark = ThemeModel(
    name: 'داكن',
    isDark: true,
    contentColor: 0xFFFFFFFF,
    bgColor: 0xFF000000,
    iconColor: 0xFFFFFFFF,
    cardColor: 0xFF1C1C1E,
    primaryColor: 0xFF0085FF,
    secondaryColor: _secondaryColor,
  );

  static const ThemeModel light = ThemeModel(
    name: 'فاتح',
    isDark: false,
    contentColor: 0xFF000000,
    bgColor: 0xFFF2F2F7,
    iconColor: 0xFF000000,
    cardColor: 0xFFFFFFFF,
    primaryColor: 0xFF0085FF,
    secondaryColor: _secondaryColor,
  );

  static const ThemeModel system = ThemeModel(
    name: 'تلقائي',
    isDark: false, // Default, will be overridden
    isSystem: true,
    contentColor: 0xFF4A3B32,
    bgColor: 0xFFFDF8F5,
    iconColor: 0xFF7F675B,
    cardColor: 0xFFFDF8F5,
    primaryColor: 0xFF0085FF,
    secondaryColor: 0xFFE5A212,
  );

  static const List<ThemeModel> presets = [system, warm, light, dark];
}
