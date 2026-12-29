import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_colors.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';

void main() {
  test('dark theme is the restored near-black reference', () {
    expect(AppColors.backgroundDark, const Color(0xFF101116));
    expect(AppColors.surfaceDark, const Color(0xFF191C25));
    expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.backgroundDark);
    expect(AppTheme.dark.colorScheme.surface, AppColors.surfaceDark);
    expect(AppTheme.dark.brightness, Brightness.dark);
  });
}
