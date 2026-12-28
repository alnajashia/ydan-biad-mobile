import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arabic_count.dart';
import '../../domain/entities/shipment_outcome.dart';
import '../widgets/outcome_widgets.dart';

/// «استلام الشحنة» — success screen after the verification code.
class ShipmentReceivedScreen extends StatelessWidget {
  const ShipmentReceivedScreen({
    super.key,
    this.outcome = const ShipmentOutcome(),
  });

  final ShipmentOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryFg = isDark
        ? AppColors.secondaryLight
        : AppColors.secondaryDark;
    return OutcomeScaffold(
      title: context.l10n.receivedScreenTitle,
      outcome: outcome,
      headline: context.l10n.receivedTitle,
      // Unknown count: omit the line, never invent a number.
      subtitle: outcome.parcelsCount == null
          ? ''
          : context.l10n.receivedHeadline(
              context.countLabel(
                outcome.parcelsCount!,
                ArabicCount.parcel,
                grammaticalCase: ArabicCountCase.accusative,
              ),
            ),
      onFinish: () => Navigator.of(context).popUntil((r) => r.isFirst),
      children: [
        OutcomeSummaryCard(outcome: outcome),
        // No code returned by the backend: no code card at all,
        // never a placeholder code.
        if (outcome.branchConfirmationCode.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: AppRadius.borderLg,
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryTint(theme.brightness),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.key_outlined, color: secondaryFg),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.branchCode,
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            outcome.branchConfirmationCode,
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.copy_outlined,
                        color: AppColors.secondary,
                      ),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: outcome.branchConfirmationCode),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(content: Text(context.l10n.codeCopied)),
                            );
                        }
                      },
                    ),
                  ],
                ),
                const Divider(height: AppSpacing.xl),
                Text(
                  context.l10n.giveCodeToBranch,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(context.l10n.orderStatus, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.secondaryTint(theme.brightness),
            borderRadius: AppRadius.borderLg,
            border: Border.all(color: AppColors.secondary),
          ),
          child: Text(
            context.l10n.receivedFromCustomer,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(color: secondaryFg),
          ),
        ),
      ],
    );
  }
}
