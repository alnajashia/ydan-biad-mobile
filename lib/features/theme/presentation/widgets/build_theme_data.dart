import 'package:dahah/features/theme/core/app_spacing.dart';
import 'package:flutter/material.dart';

ThemeData buildThemeData(dynamic resolvedTheme) {
  final contentColor = Color(resolvedTheme.contentColor);
  final bgColor = Color(resolvedTheme.bgColor);
  final iconColor = Color(resolvedTheme.iconColor);
  final cardColor = Color(resolvedTheme.cardColor);
  final primaryColor = Color(resolvedTheme.primaryColor);
  final secondaryColor = Color(resolvedTheme.secondaryColor);
  return ThemeData(
    fontFamily: 'Almarai',
    colorScheme: ColorScheme(
      brightness: resolvedTheme.isDark ? Brightness.dark : Brightness.light,
      primary: primaryColor,
      onPrimary: bgColor,
      secondary: secondaryColor,
      onSecondary: bgColor,
      tertiary: iconColor,
      onTertiary: bgColor,
      error: Colors.red,
      onError: Colors.white,
      surface: cardColor,
      onSurface: contentColor,
    ),
    scaffoldBackgroundColor: bgColor,
    appBarTheme: AppBarTheme(
      backgroundColor: bgColor,
      foregroundColor: contentColor,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Almarai',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: contentColor,
      ),
      iconTheme: IconThemeData(color: iconColor),
    ),
    bottomAppBarTheme: BottomAppBarThemeData(color: bgColor),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: bgColor,
      indicatorColor: iconColor.withValues(alpha: 0.2),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          color: contentColor,
          fontFamily: 'Almarai',
          fontWeight: FontWeight.w600,
        ),
      ),
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: iconColor)),
    ),
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        color: contentColor,
        fontFamily: 'Almarai',
        fontWeight: FontWeight.bold,
      ),
      headlineMedium: TextStyle(
        color: contentColor,
        fontFamily: 'Almarai',
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(color: contentColor, fontFamily: 'Almarai'),
      bodyMedium: TextStyle(color: contentColor, fontFamily: 'Almarai'),
      labelLarge: TextStyle(
        color: contentColor,
        fontFamily: 'Almarai',
        fontWeight: FontWeight.w600,
      ),
    ),

    // تطبيق النسبة الذهبية على الأزرار
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: resolvedTheme.isDark ? Colors.black : Colors.white,
        elevation: 0,
        // استخدام md (13) رأسي و xl (34) أفقي بناءً على النسبة الذهبية
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.xl,
        ),
        textStyle: const TextStyle(
          fontFamily: 'Almarai',
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg), // 13
        ),
      ),
    ),

    // تطبيق النسبة الذهبية على الكروت
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 2,
      margin: const EdgeInsets.all(AppSpacing.md), // 13
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl), // 21
      ),
    ),

    // تطبيق النسبة الذهبية على الديالوج
    dialogTheme: DialogThemeData(
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      // مسافة داخلية متناسقة
      actionsPadding: const EdgeInsets.all(AppSpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusXxl), // 34
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'Almarai',
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: contentColor,
      ),
      contentTextStyle: TextStyle(
        fontFamily: 'Almarai',
        fontSize: 14,
        color: contentColor.withValues(alpha: 0.8),
      ),
    ),
    iconTheme: IconThemeData(color: iconColor),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: iconColor,
      foregroundColor: bgColor,
    ),
    useMaterial3: true,
  );
}
