import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_explanation.dart';

/// «أدفع رسوم توصيل المستلم إلى منزله» (Ahmed, 2026-12-28) —
/// shared by shipment creation (recipient step) and sender edit.
/// The fee amount is always shown next to the toggle: the chosen
/// delivery branch's resolved delivery price (its district's
/// price, else its city's). No branch / no price is said plainly,
/// never «مجاني» or 0. On = sender prepays, recipient request 0
/// («مدفوعة من المرسل»); off = recipient pays the fee himself.
class HomeDeliveryPrepaidToggle extends StatelessWidget {
  const HomeDeliveryPrepaidToggle({
    super.key,
    required this.value,
    required this.feeAmount,
    required this.branchChosen,
    required this.onChanged,
  });

  final bool value;

  /// «رسوم التوصيل إلى المنزل» for the chosen delivery branch.
  final double? feeAmount;
  final bool branchChosen;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final fee = Formatters.priceValue(feeAmount);
    return Container(
      decoration: BoxDecoration(
        color: value
            ? AppColors.primaryTint(theme.brightness)
            : theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(
          color: value ? AppColors.primary : theme.dividerColor,
          width: value ? 1.4 : 1,
        ),
      ),
      child: Row(
        // Info icon on the physical LEFT of the card; the
        // explanation lives in its sheet, not under the title.
        textDirection: TextDirection.ltr,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: InfoExplanationButton(
              title: l10n.homeDeliveryPrepaidToggle,
              body: l10n.homeDeliveryPrepaidNote,
            ),
          ),
          Expanded(
            child: Directionality(
              textDirection: Directionality.of(context),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                value: value,
                onChanged: onChanged,
                activeThumbColor: AppColors.primary,
                title: Text(
                  l10n.homeDeliveryPrepaidToggle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    '${l10n.homeDeliveryFeeLabel}: '
                    '${fee == null ? (branchChosen ? l10n.homeDeliveryFeeUnset : l10n.homeDeliveryFeeChooseBranch) : '$fee ريال'}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
