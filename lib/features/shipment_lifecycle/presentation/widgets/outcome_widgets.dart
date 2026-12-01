import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/shipment_outcome.dart';

/// The big turquoise success check used by both outcome screens.
class SuccessBadge extends StatelessWidget {
  const SuccessBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 170,
      decoration: const BoxDecoration(
        color: AppColors.secondary,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.check, color: AppColors.white, size: 100),
    );
  }
}

/// «الوزن الإجمالي / السعر النهائي» bordered summary card.
class OutcomeSummaryCard extends StatelessWidget {
  const OutcomeSummaryCard({super.key, required this.outcome});

  final ShipmentOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          _Row(
            label: context.l10n.totalWeight,
            value: context.l10n.weightKg(outcome.weightValue),
          ),
          const SizedBox(height: AppSpacing.md),
          _Row(
            label: context.l10n.finalPrice,
            value: context.l10n.priceRial(outcome.priceValue),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
        Text(value, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

/// Shared scaffold for the outcome screens: tracking number under
/// the title, success badge, headline, subtitle, then [children],
/// finished by the orange «إنهاء» button.
class OutcomeScaffold extends StatelessWidget {
  const OutcomeScaffold({
    super.key,
    required this.title,
    required this.outcome,
    required this.headline,
    required this.subtitle,
    required this.children,
    required this.onFinish,
  });

  final String title;
  final ShipmentOutcome outcome;
  final String headline;
  final String subtitle;
  final List<Widget> children;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                outcome.trackingLabel,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xxl),
              const Center(child: SuccessBadge()),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                headline,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xxl),
              ...children,
              const SizedBox(height: AppSpacing.xxl),
              AppButton(label: context.l10n.finish, onPressed: onFinish),
            ],
          ),
        ),
      ),
    );
  }
}
