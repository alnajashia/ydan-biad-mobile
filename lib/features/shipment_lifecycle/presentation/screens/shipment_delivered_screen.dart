import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/arabic_count.dart';

import '../../domain/entities/shipment_outcome.dart';
import '../widgets/outcome_widgets.dart';

/// «تسليم الشحنة» — success screen when the shipment reaches the
/// recipient («تم تسليم … للموصل»).
class ShipmentDeliveredScreen extends StatelessWidget {
  const ShipmentDeliveredScreen({
    super.key,
    this.outcome = const ShipmentOutcome(),
  });

  final ShipmentOutcome outcome;

  @override
  Widget build(BuildContext context) {
    return OutcomeScaffold(
      title: context.l10n.deliveredScreenTitle,
      outcome: outcome,
      headline: context.l10n.deliveredTitle,
      subtitle: outcome.parcelsCount == null
          ? ''
          : context.l10n.deliveredHeadline(
              context.countLabel(
                outcome.parcelsCount!,
                ArabicCount.parcel,
                grammaticalCase: ArabicCountCase.accusative,
              ),
            ),
      onFinish: () => Navigator.of(context).popUntil((r) => r.isFirst),
      children: [OutcomeSummaryCard(outcome: outcome)],
    );
  }
}
