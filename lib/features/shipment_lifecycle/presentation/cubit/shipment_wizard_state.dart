import 'package:equatable/equatable.dart';

import '../../domain/entities/shipment_draft.dart';

enum ShipmentWizardStatus { editing, confirmed }

class ShipmentWizardState extends Equatable {
  const ShipmentWizardState({
    this.step = 0,
    this.draft = const ShipmentDraft(),
    this.status = ShipmentWizardStatus.editing,
  });

  /// 0 recipient, 1 details, 2 pickup, 3 review.
  final int step;
  final ShipmentDraft draft;
  final ShipmentWizardStatus status;

  bool get isFirstStep => step == 0;
  bool get isReviewStep => step == 3;

  ShipmentWizardState copyWith({
    int? step,
    ShipmentDraft? draft,
    ShipmentWizardStatus? status,
  }) {
    return ShipmentWizardState(
      step: step ?? this.step,
      draft: draft ?? this.draft,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [step, draft, status];
}
