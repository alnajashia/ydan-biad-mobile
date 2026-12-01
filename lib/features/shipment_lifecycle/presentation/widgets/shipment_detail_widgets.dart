import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../labels.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/parcel.dart';

/// Selectable parcel-type tile (step 2): light orange fill + orange
/// icon/label when selected, muted grey otherwise.
class ParcelTypeTile extends StatelessWidget {
  const ParcelTypeTile({
    super.key,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final ParcelType type;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (type) {
    ParcelType.documents => Icons.description_outlined,
    ParcelType.parcel => Icons.inventory_2_outlined,
    ParcelType.electronics => Icons.devices_outlined,
    ParcelType.clothes => Icons.checkroom_outlined,
    ParcelType.food => Icons.restaurant_outlined,
    ParcelType.medicine => Icons.medication_outlined,
    ParcelType.books => Icons.menu_book_outlined,
    ParcelType.cosmetics => Icons.spa_outlined,
    ParcelType.toys => Icons.toys_outlined,
    ParcelType.furniture => Icons.chair_outlined,
    ParcelType.other => Icons.more_horiz,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? AppColors.primary
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderMd,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryLight
              : theme.colorScheme.surfaceContainerLow,
          borderRadius: AppRadius.borderMd,
          border: Border.all(
            color: selected
                ? AppColors.primary
                : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, color: color, size: 22),
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  type.labelFor(context.l10n),
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «عدد العناصر» counter (step 2): dark square − / + buttons around
/// the current count, inside one bordered field.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 999,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Row(
        children: [
          _StepButton(
            icon: Icons.remove,
            onTap: value > min ? () => onChanged(value - 1) : null,
          ),
          Expanded(
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
          ),
          _StepButton(
            icon: Icons.add,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Material(
        color: AppColors.textPrimary,
        borderRadius: AppRadius.borderSm,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderSm,
          child: SizedBox(
            width: 30,
            height: 30,
            child: Icon(icon, color: AppColors.white, size: 18),
          ),
        ),
      ),
    );
  }
}
