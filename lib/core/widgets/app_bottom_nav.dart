import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Floating pill bottom navigation (الرئيسية / شحناتي / تتبع /
/// حسابي) with a separate circular action button beside it
/// (Ahmed's reference): the selected tab is an orange pill
/// with icon + label, the rest are quiet icons with small
/// labels, on a rounded surface bar with a soft shadow. The
/// round action button (create on Home, search on Shipments /
/// Tracking, none on Account) floats next to the bar in the
/// same surface style; disabled it greys out and ignores taps
/// (pending activation). Tab badges are brand-orange with a
/// surface ring so they read on light and dark alike.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.actionIcon,
    this.onAction,
    this.actionEnabled = true,
    this.actionTooltip,
    this.badges = const {},
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Icon of the separate circular action button; null hides it
  /// (Account tab) and the pill bar takes the full width.
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool actionEnabled;
  final String? actionTooltip;

  /// Brand badge counts by tab index (0 hides the badge).
  final Map<int, int> badges;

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
    final bar = Container(
      height: 70,
      padding: const EdgeInsets.all(4),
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
              flex: 1,
              child: InkWell(
                onTap: () => onTap(i),
                borderRadius: AppRadius.borderPill,
                child: AnimatedContainer(
                  duration: AppDurations.normal,
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    vertical: 3,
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _badgedIcon(context, i),
                      const SizedBox(height: 3),
                      Text(
                        labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: i == currentIndex
                              ? AppColors.onPrimary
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
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(child: bar),
            if (actionIcon != null) ...[
              const SizedBox(width: AppSpacing.md),
              _actionButton(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _badgedIcon(BuildContext context, int i) {
    final theme = Theme.of(context);
    final icon = Icon(
      i == currentIndex ? activeIcons[i] : icons[i],
      size: 29,
      color: i == currentIndex
          ? AppColors.onPrimary
          : theme.colorScheme.onSurfaceVariant,
    );
    final count = badges[i] ?? 0;
    if (count <= 0) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        PositionedDirectional(
          top: -6,
          end: -8,
          child: Container(
            constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppRadius.borderPill,
              border: Border.all(
                color: i == currentIndex
                    ? AppColors.onPrimary
                    : theme.colorScheme.surface,
                width: 1.5,
              ),
            ),
            child: Text(
              count > 9 ? '9+' : '$count',
              style: const TextStyle(
                color: AppColors.onPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionButton(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = actionEnabled && onAction != null;
    final button = Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: enabled ? AppColors.primary : theme.colorScheme.surface,
        // No stroke and no shadow ring around the action
        // button (Ahmed).
        shape: const CircleBorder(),
        elevation: 0,
        shadowColor: AppColors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onAction : null,
          child: SizedBox(
            width: 64,
            height: 70,
            // The «+» is a bold glyph, not a thin icon (Ahmed).
            child: Center(
              child: actionIcon == Icons.add_rounded
                  ? Text(
                      '+',
                      style: TextStyle(
                        fontSize: 36,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: enabled
                            ? AppColors.onPrimary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  : Icon(
                      actionIcon,
                      size: 28,
                      color: enabled
                          ? AppColors.onPrimary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
            ),
          ),
        ),
      ),
    );
    final tooltip = actionTooltip;
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}
