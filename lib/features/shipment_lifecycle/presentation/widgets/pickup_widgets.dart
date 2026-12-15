import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/shipment_draft.dart';
import '../labels.dart';

/// Radio option for the pickup method (step 3) with brightness-aware teal tint.
class PickupMethodOption extends StatelessWidget {
  const PickupMethodOption({
    super.key,
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PickupMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderMd,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondaryTint(theme.brightness) : null,
          borderRadius: AppRadius.borderMd,
          border: selected
              ? Border.all(color: AppColors.secondary, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            _RadioDot(selected: selected),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                method.labelFor(context.l10n),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Selectable time-slot chip (step 3): brightness-aware teal tint when selected.
class TimeSlotChip extends StatelessWidget {
  const TimeSlotChip({
    super.key,
    required this.slot,
    required this.selected,
    required this.onTap,
    this.label,
  });

  final PickupTimeSlot slot;

  /// Branch-hours label (e.g. «8 ص - 12 م»); falls back to the
  /// slot's default label.
  final String? label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderMd,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryTint(theme.brightness)
              : theme.colorScheme.surfaceContainerLow,
          borderRadius: AppRadius.borderMd,
          border: Border.all(
            color: selected
                ? AppColors.secondary
                : theme.colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _RadioDot(selected: selected),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                label ?? slot.labelFor(context.l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: selected
                      ? (isDark
                            ? AppColors.secondaryLight
                            : AppColors.secondaryDark)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Map area (step 3) that adapts cleanly to both Light and Dark themes.
class MapPlaceholder extends StatelessWidget {
  const MapPlaceholder({
    super.key,
    required this.onPickLocation,
    this.latitude,
    this.areaName,
  });

  final VoidCallback onPickLocation;
  final double? latitude;
  final String? areaName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.surfaceMutedDark : const Color(0xFFEDF2F7),
      borderRadius: AppRadius.borderLg,
      child: InkWell(
        onTap: onPickLocation,
        borderRadius: AppRadius.borderLg,
        child: Container(
          height: 156,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: AppRadius.borderLg,
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on, color: AppColors.primary, size: 46),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 18, color: theme.colorScheme.onSurface),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    latitude == null
                        ? context.l10n.mapPick
                        : context.l10n.mapChange,
                    style: theme.textTheme.titleSmall,
                  ),
                ],
              ),
              if (latitude != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: AppRadius.borderSm,
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          areaName ?? context.l10n.mapPicked,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One label/value row on the review step.
class ReviewRow extends StatelessWidget {
  const ReviewRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: theme.textTheme.titleSmall),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

/// Radio indicator drawn manually.
class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? AppColors.secondary
              : Theme.of(context).colorScheme.outline,
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 11,
                height: 11,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.secondary,
                ),
              ),
            )
          : null,
    );
  }
}
