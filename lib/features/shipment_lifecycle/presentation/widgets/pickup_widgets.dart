import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../labels.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/shipment_draft.dart';

/// Radio option for the pickup method (step 3). The selected option
/// sits in a turquoise-tinted rounded container, as in the design.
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
          color: selected ? AppColors.secondaryLight : null,
          borderRadius: AppRadius.borderMd,
          border: selected
              ? Border.all(color: AppColors.secondary, width: 1.2)
              : null,
        ),
        child: Row(
          children: [
            _RadioDot(selected: selected),
            const SizedBox(width: AppSpacing.sm),
            Text(
              method.labelFor(context.l10n),
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Selectable time-slot chip (step 3): turquoise tint when selected,
/// muted grey otherwise.
class TimeSlotChip extends StatelessWidget {
  const TimeSlotChip({
    super.key,
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  final PickupTimeSlot slot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderMd,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryLight
              : theme.colorScheme.surfaceContainerLow,
          borderRadius: AppRadius.borderMd,
          border: Border.all(
            color: selected
                ? AppColors.secondary
                : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _RadioDot(selected: selected),
            Text(
              slot.labelFor(context.l10n),
              style: theme.textTheme.titleSmall?.copyWith(
                color: selected
                    ? AppColors.secondaryDark
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Map area (step 3), per the design: a map-toned box with the big
/// orange pin and the «+ تحديد الموقع على الخريطة» caption inside it;
/// the whole box is the tap target that opens the map picker.
class MapPlaceholder extends StatelessWidget {
  const MapPlaceholder({
    super.key,
    required this.onPickLocation,
    this.latitude,
    this.areaName,
  });

  final VoidCallback onPickLocation;

  /// Set once the user has picked a location.
  final double? latitude;

  /// The picked location's area name — what the user actually
  /// needs to see; raw coordinates are never displayed.
  final String? areaName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: const Color(0xFFEDE8DC),
      borderRadius: AppRadius.borderLg,
      child: InkWell(
        onTap: onPickLocation,
        borderRadius: AppRadius.borderLg,
        child: Container(
          height: 150,
          width: double.infinity,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on, color: AppColors.primary, size: 46),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add, size: 18),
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
                    color: AppColors.white,
                    borderRadius: AppRadius.borderSm,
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
                            color: AppColors.textPrimary,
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
            width: 110,
            child: Text(label, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(width: AppSpacing.lg),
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

/// Radio indicator drawn manually (avoids the deprecated
/// Radio groupValue API on current Flutter).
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
              ? AppColors.secondaryDark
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
                  color: AppColors.secondaryDark,
                ),
              ),
            )
          : null,
    );
  }
}
