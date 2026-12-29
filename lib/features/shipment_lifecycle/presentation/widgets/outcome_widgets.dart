import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../domain/entities/shipment_outcome.dart';

/// The animated success confirmation used by both outcome
/// screens (shipment received / delivered).
class SuccessBadge extends StatelessWidget {
  const SuccessBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppLottie(
      asset: AppLottieAssets.successConfirmation,
      size: 190,
      repeat: false,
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
            value: outcome.weightValue == null
                ? context.l10n.weightPending
                : context.l10n.weightKg(outcome.weightValue!),
          ),
          const SizedBox(height: AppSpacing.md),
          _Row(
            label: context.l10n.finalPrice,
            value: outcome.priceValue == null
                ? context.l10n.pricePending
                : context.l10n.priceRial(outcome.priceValue!),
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
      appBar: AppHeader(title: title),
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
              if (outcome.trackingLabel.isNotEmpty) ...[
                Text(
                  outcome.trackingLabel,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
              const Center(child: SuccessBadge()),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                headline,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              if (subtitle.isNotEmpty)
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
