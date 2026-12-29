import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_header.dart';

/// Centered elevated card used across the auth & registration
/// flow, headed by the modern logo (the same asset as the
/// splash) — login and every registration step alike.
class AuthCard extends StatelessWidget {
  const AuthCard({
    super.key,
    required this.title,
    required this.children,
    this.logoSize = 96,
    this.onBack,
    this.backEnabled = true,
  });

  final String title;
  final List<Widget> children;

  /// 0 hides the logo (minimal screens like forgot password).
  final double logoSize;

  /// When set, the header is one row (Ahmed, 2026-12-29): back
  /// at the start, title centered — never a back button on its
  /// own row below the title.
  final VoidCallback? onBack;
  final bool backEnabled;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: AppRadius.borderXl,
                border: Border.all(color: context.theme.dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (logoSize > 0) ...[
                    Center(
                      child: ClipRRect(
                        borderRadius: AppRadius.borderXl,
                        child: Image.asset(
                          'assets/images/logo_ydan_biad.png',
                          width: logoSize,
                          height: logoSize,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (onBack != null)
                    AppHeaderRow(
                      title: title,
                      onBack: onBack,
                      backEnabled: backEnabled,
                      titleStyle: context.textTheme.headlineMedium,
                    )
                  else
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: context.textTheme.headlineMedium,
                    ),
                  const SizedBox(height: AppSpacing.xl),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
