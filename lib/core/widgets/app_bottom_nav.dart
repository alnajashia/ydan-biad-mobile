import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The app's main bottom navigation (الرئيسية / شحناتي / تتبع /
/// حسابي), with filled active icons, crisp typography, and subtle
/// elevation inspired by modern fintech/delivery navigation bars.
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
    final labels = [
      context.l10n.navHome,
      context.l10n.navShipments,
      context.l10n.navTracking,
      context.l10n.navAccount,
    ];
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant, width: 1),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D111827),
            blurRadius: 14,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.sm,
            horizontal: AppSpacing.xs,
          ),
          child: Row(
            children: [
              for (var i = 0; i < icons.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    borderRadius: AppRadius.borderMd,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            i == currentIndex ? activeIcons[i] : icons[i],
                            size: 25,
                            color: i == currentIndex
                                ? AppColors.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: i == currentIndex
                                  ? FontWeight.w800
                                  : FontWeight.w400,
                              color: i == currentIndex
                                  ? AppColors.primary
                                  : theme.colorScheme.onSurfaceVariant,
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
      ),
    );
  }
}
