import 'package:flutter/material.dart';

class AppSpacing {
  // القاعدة الأساسية المبنية على النسبة الذهبية (تقريباً 1.618)
  static const double base = 8.0;
  
  static const double xs = 5.0;     // base / 1.618
  static const double sm = 8.0;     // Base
  static const double md = 13.0;    // base * 1.618 (بالتقريب)
  static const double lg = 21.0;    // md * 1.618 (بالتقريب)
  static const double xl = 34.0;    // lg * 1.618 (بالتقريب)
  static const double xxl = 55.0;   // xl * 1.618 (بالتقريب)

  // الحواف الدائرية المبنية على النسبة الذهبية
  static const double radiusSm = 5.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 13.0;
  static const double radiusXl = 21.0;
  static const double radiusXxl = 34.0;

  // للمسافات الرأسية الجاهزة (SizedBox)
  static const Widget verticalXs = SizedBox(height: xs);
  static const Widget verticalSm = SizedBox(height: sm);
  static const Widget verticalMd = SizedBox(height: md);
  static const Widget verticalLg = SizedBox(height: lg);
  static const Widget verticalXl = SizedBox(height: xl);

  // للمسافات الأفقية الجاهزة (SizedBox)
  static const Widget horizontalXs = SizedBox(width: xs);
  static const Widget horizontalSm = SizedBox(width: sm);
  static const Widget horizontalMd = SizedBox(width: md);
  static const Widget horizontalLg = SizedBox(width: lg);
  static const Widget horizontalXl = SizedBox(width: xl);
}
