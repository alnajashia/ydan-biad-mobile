import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/shipment_draft.dart';
import 'shipment_wizard_state.dart';

/// Drives the 4-step «طلب شحنة جديدة» wizard: one shared draft,
/// forward/back navigation, and final confirmation.
class ShipmentWizardCubit extends Cubit<ShipmentWizardState> {
  /// [initialStep] exists for deep links, tests and screenshot
  /// harnesses; the app itself always starts at step 0.
  ShipmentWizardCubit({int initialStep = 0})
      : super(ShipmentWizardState(
          step: initialStep.clamp(0, stepCount - 1),
        ));

  static const int stepCount = 4;

  void updateDraft(ShipmentDraft draft) => emit(state.copyWith(draft: draft));

  void next() {
    if (state.step < stepCount - 1) emit(state.copyWith(step: state.step + 1));
  }

  void back() {
    if (state.step > 0) emit(state.copyWith(step: state.step - 1));
  }

  void goTo(int step) {
    if (step >= 0 && step < stepCount) emit(state.copyWith(step: step));
  }

  /// No shipments endpoint exists in the backend yet; confirmation
  /// completes the local lifecycle of the request.
  void confirm() =>
      emit(state.copyWith(status: ShipmentWizardStatus.confirmed));

  void reset() => emit(const ShipmentWizardState());
}
