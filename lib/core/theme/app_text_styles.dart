import 'package:flutter/material.dart';

/// Almarai type scale. Weights available in the bundled font:
/// 300 Light, 400 Regular, 700 Bold, 800 ExtraBold.
/// Build the scale per brightness via [AppTextStyles.light]/[.dark];
/// in widgets prefer `Theme.of(context).textTheme`.
abstract final class AppTextStyles {
  static const String fontFamily = 'Almarai';

  static TextTheme build(Color primary, Color secondary) {
    TextStyle s(
      double size,
      FontWeight weight, {
      Color? color,
      double height = 1.45,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color ?? primary,
      height: height,
    );

    return TextTheme(
      displayLarge: s(32, FontWeight.w800, height: 1.3),
      displayMedium: s(28, FontWeight.w800, height: 1.35),
      headlineLarge: s(24, FontWeight.w800),
      headlineMedium: s(22, FontWeight.w700),
      headlineSmall: s(20, FontWeight.w700),
      titleLarge: s(18, FontWeight.w700),
      titleMedium: s(16, FontWeight.w700),
      titleSmall: s(14, FontWeight.w700),
      bodyLarge: s(16, FontWeight.w400, height: 1.6),
      bodyMedium: s(14, FontWeight.w400, height: 1.6, color: secondary),
      bodySmall: s(12, FontWeight.w400, height: 1.5, color: secondary),
      labelLarge: s(16, FontWeight.w700, height: 1.2),
      labelMedium: s(14, FontWeight.w700, height: 1.2),
      labelSmall: s(12, FontWeight.w700, height: 1.2, color: secondary),
    );
  }
}
