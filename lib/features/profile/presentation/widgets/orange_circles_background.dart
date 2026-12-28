import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Translucent brand-orange circles behind profile surfaces
/// (Ahmed approved): soft depth on the light canvas, a gentler
/// glow on dark, never competing with the cards.
class OrangeCirclesBackground extends StatelessWidget {
  const OrangeCirclesBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget circle(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (isDark ? const Color(0xFFFF8A50) : AppColors.primary)
            .withValues(alpha: alpha),
      ),
    );
    return Stack(
      children: [
        PositionedDirectional(
          top: -90,
          end: -70,
          child: circle(240, isDark ? 0.23 : 0.14),
        ),
        PositionedDirectional(
          top: 180,
          start: -110,
          child: circle(220, isDark ? 0.18 : 0.10),
        ),
        PositionedDirectional(
          bottom: -80,
          end: -40,
          child: circle(200, isDark ? 0.20 : 0.12),
        ),
        child,
      ],
    );
  }
}
