import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';

/// First-launch onboarding (shown once, until [onFinished]):
/// three pages in the app's brand style — what the app does,
/// live tracking, and safe hand-over — with skip and next.
/// Finishing (or skipping) hands over to the login flow.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == 2) {
      widget.onFinished();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = <(Widget, String, String)>[
      (
        SvgPicture.asset('assets/images/parcel_header.svg', height: 170),
        l10n.onb1Title,
        l10n.onb1Body,
      ),
      (
        const _OnbIcon(icon: Icons.gps_fixed, color: AppColors.secondary),
        l10n.onb2Title,
        l10n.onb2Body,
      ),
      (
        const _OnbIcon(
          icon: Icons.verified_user_outlined,
          color: AppColors.primary,
        ),
        l10n.onb3Title,
        l10n.onb3Body,
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: widget.onFinished,
                child: Text(l10n.skip),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      pages[i].$1,
                      const SizedBox(height: AppSpacing.xxl),
                      Text(
                        pages[i].$2,
                        textAlign: TextAlign.center,
                        style: context.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        pages[i].$3,
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyLarge?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.primary : AppColors.border,
                      borderRadius: AppRadius.borderPill,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.page),
              child: AppButton(
                label: _page == 2 ? l10n.onbStart : l10n.next,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnbIcon extends StatelessWidget {
  const _OnbIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      height: 150,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 72, color: color),
    );
  }
}
