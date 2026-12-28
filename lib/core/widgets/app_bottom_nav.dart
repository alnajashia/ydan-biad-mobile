import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Floating pill bottom navigation (الرئيسية / شحناتي / تتبع /
/// حسابي): the selected tab is an orange pill with icon +
/// label, the rest are quiet icons with small labels, on a
/// rounded surface bar with a soft shadow. Works light/dark.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const List<IconData> icons = [
    Icons.home_outlined,
    Icons.inventory_2_outlined,
    Icons.gps_fixed,
    Icons.person_outline,
  ];

  static const List<IconData> activeIcons = [
    Icons.home_rounded,
    Icons.inventory_2_rounded,
    Icons.gps_fixed,
    Icons.person_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final labels = [
      context.l10n.navHome,
      context.l10n.navShipments,
      context.l10n.navTracking,
      context.l10n.navAccount,
    ];
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: AppRadius.borderPill,
          border: Border.all(color: theme.colorScheme.outlineVariant),
          boxShadow: isDark ? AppShadows.none : AppShadows.raised,
        ),
        child: Row(
          children: [
            for (var i = 0; i < icons.length; i++)
              Expanded(
                flex: i == currentIndex ? 3 : 2,
                child: InkWell(
                  onTap: () => onTap(i),
                  borderRadius: AppRadius.borderPill,
                  child: AnimatedContainer(
                    duration: AppDurations.normal,
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                      horizontal: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: i == currentIndex
                          ? AppColors.primary
                          : AppColors.transparent,
                      borderRadius: AppRadius.borderPill,
                      boxShadow: i == currentIndex
                          ? AppShadows.brand
                          : AppShadows.none,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          i == currentIndex ? activeIcons[i] : icons[i],
                          size: 23,
                          color: i == currentIndex
                              ? AppColors.onPrimary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: i == currentIndex
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: i == currentIndex
                                  ? AppColors.onPrimary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
