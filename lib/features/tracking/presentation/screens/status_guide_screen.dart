import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../shipment_lifecycle/presentation/shipment_status_map.dart';
import '../../../../core/widgets/app_header.dart';

/// «شرح حالات الشحنة» — Ahmed's 9 statuses with his descriptions
/// verbatim, in journey order then the two exceptions. The
/// shipment's current status (when opened from its details) is
/// highlighted.
class StatusGuideScreen extends StatelessWidget {
  const StatusGuideScreen({super.key, this.currentStatus});

  final String? currentStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppHeader(title: context.l10n.statusGuideTitle),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.page),
          itemCount: allShipmentStatuses.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, i) {
            final status = allShipmentStatuses[i];
            final isCurrent = status == currentStatus;
            final isException = status == 'cancelled' || status == 'on_hold';
            final dotColor = status == 'delivered'
                ? AppColors.secondary
                : status == 'cancelled'
                ? AppColors.error
                : status == 'on_hold'
                ? AppColors.warning
                : AppColors.primary;
            return Card(
              shape: isCurrent
                  ? RoundedRectangleBorder(
                      borderRadius: AppRadius.borderLg,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    )
                  : null,
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: isException
                          ? Icon(
                              status == 'cancelled'
                                  ? Icons.cancel_outlined
                                  : Icons.pause_circle_outline,
                              size: 18,
                              color: AppColors.white,
                            )
                          : Text(
                              '${i + 1}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shipmentStatusLabel(status, context.l10n),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: isCurrent ? AppColors.primary : null,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            shipmentStatusDescription(status, context.l10n),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
