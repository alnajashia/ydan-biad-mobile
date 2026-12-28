import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'shipment_status.dart';

/// One recent-shipment row on the home screen.
class ShipmentCard extends StatelessWidget {
  const ShipmentCard({
    super.key,
    required this.id,
    required this.route,
    required this.status,
    this.weightLabel,
    this.priceLabel,
    this.onTap,
  });

  final String id;
  final String route;
  final String status;

  /// Real weight / price (or «لم يوزن بعد» / «لم يحسب بعد»).
  final String? weightLabel;
  final String? priceLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: context.theme.dividerColor),
        boxShadow: isDark ? AppShadows.none : AppShadows.card,
      ),
      child: Material(
        color: AppColors.transparent,
        borderRadius: AppRadius.borderLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderLg,
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryTint(theme.brightness),
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: const Icon(
                    Icons.local_shipping_outlined,
                    color: AppColors.secondary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${context.l10n.shipmentWord} #$id',
                        style: context.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        route,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      if (weightLabel != null || priceLabel != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          [
                            if (weightLabel != null) weightLabel!,
                            if (priceLabel != null) priceLabel!,
                          ].join('  ·  '),
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      // Status pill under the route, not beside it:
                      // long labels («بانتظار مندوب استلام الشحنة»)
                      // squeezed the text column to one letter
                      // per line when the pill shared the row.
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ShipmentStatus(status: status),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
