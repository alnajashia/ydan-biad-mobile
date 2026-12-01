import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import 'shipment_status.dart';

/// One recent-shipment row on the home screen (Ahmed's card).
class ShipmentCard extends StatelessWidget {
  const ShipmentCard({
    super.key,
    required this.id,
    required this.route,
    required this.status,
  });

  final String id;
  final String route;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: context.theme.dividerColor),
      ),
      child: Row(
        children: [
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
              ],
            ),
          ),
          ShipmentStatus(status: status),
        ],
      ),
    );
  }
}
