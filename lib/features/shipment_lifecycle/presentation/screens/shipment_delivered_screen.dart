import 'package:flutter/material.dart';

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
      title: 'تسليم الشحنة',
      outcome: outcome,
      headline: 'تم تسليم شحنتك بنجاح',
      subtitle: 'تم تسليم ${outcome.parcelsCount} طرود للموصل',
      onFinish: () => Navigator.of(context).popUntil((r) => r.isFirst),
      children: [OutcomeSummaryCard(outcome: outcome)],
    );
  }
}
