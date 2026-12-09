import '../../../l10n/app_localizations.dart';

/// The owner's 8 customer shipment states (spec §3.1), mapped from
/// the backend `ShipmentStatus` values (Phase 8):
///
/// pending → عند المرسل
/// with_pickup_courier → عند الموصل (مدينة المرسل)
/// at_branch → الفرع المصدر
/// in_warehouse → انتظار
/// in_transit → في الطريق
/// arrived_at_destination_branch → الفرع الوجهة
/// awaiting_delivery → بانتظار التوصيل (between الفرع الوجهة and
///   عند الموصل — it shares the destination-branch stage)
/// out_for_delivery → عند الموصل (مدينة المستلم)
/// delivered → عند المتسلم
///
/// The backend also has `cancelled` / `rejected`, which are
/// terminal states outside the 8-stage journey.
enum ShipmentJourneyStage {
  atSender,
  withPickupCourier,
  atSourceBranch,
  waiting,
  inTransit,
  atDestinationBranch,
  outForDelivery,
  delivered,
}

extension ShipmentJourneyStageLabel on ShipmentJourneyStage {
  String labelFor(AppLocalizations l10n) => switch (this) {
    ShipmentJourneyStage.atSender => l10n.stAtSender,
    ShipmentJourneyStage.withPickupCourier => l10n.stWithPickupCourier,
    ShipmentJourneyStage.atSourceBranch => l10n.stAtSourceBranch,
    ShipmentJourneyStage.waiting => l10n.stWaiting,
    ShipmentJourneyStage.inTransit => l10n.stInTransit,
    ShipmentJourneyStage.atDestinationBranch => l10n.stAtDestBranch,
    ShipmentJourneyStage.outForDelivery => l10n.stOutForDelivery,
    ShipmentJourneyStage.delivered => l10n.stDelivered,
  };
}

/// One step of the 8-state timeline on the shipment-details
/// screen, driven purely by the backend status.
class ShipmentJourneyStep {
  const ShipmentJourneyStep({
    required this.stage,
    required this.state,
    this.note,
  });

  final ShipmentJourneyStage stage;
  final ShipmentJourneyStepState state;

  /// Extra note for the current step (e.g. awaiting home
  /// delivery on the destination-branch stage).
  final String? note;
}

enum ShipmentJourneyStepState { done, current, pending }

/// Maps a raw backend status to the owner's label.
String shipmentStatusLabel(String rawStatus, AppLocalizations l10n) =>
    switch (rawStatus) {
      'pending' => l10n.stAtSender,
      'with_pickup_courier' => l10n.stWithPickupCourier,
      'at_branch' => l10n.stAtSourceBranch,
      'in_warehouse' => l10n.stWaiting,
      'in_transit' => l10n.stInTransit,
      'arrived_at_destination_branch' => l10n.stAtDestBranch,
      'awaiting_delivery' => l10n.stAwaitingDelivery,
      'out_for_delivery' => l10n.stOutForDelivery,
      'delivered' => l10n.stDelivered,
      'cancelled' => l10n.stCancelled,
      'rejected' => l10n.stRejected,
      _ => l10n.stUnknown,
    };

/// The 8-stage timeline for a backend status. `awaiting_delivery`
/// sits between the destination branch and the delivery courier:
/// the destination-branch stage is done and the journey waits
/// there for the home-delivery request to be acted on, so the
/// current step is the destination branch with an awaiting note.
List<ShipmentJourneyStep> shipmentJourneySteps(
  String rawStatus,
  AppLocalizations l10n,
) {
  final currentIndex = switch (rawStatus) {
    'pending' => 0,
    'with_pickup_courier' => 1,
    'at_branch' => 2,
    'in_warehouse' => 3,
    'in_transit' => 4,
    'arrived_at_destination_branch' => 5,
    'awaiting_delivery' => 5,
    'out_for_delivery' => 6,
    'delivered' => 7,
    // Terminal states outside the journey: nothing is current;
    // the caller shows the terminal label instead.
    'cancelled' || 'rejected' => -1,
    _ => -1,
  };
  final stages = ShipmentJourneyStage.values;
  return [
    for (var i = 0; i < stages.length; i++)
      ShipmentJourneyStep(
        stage: stages[i],
        state: currentIndex < 0
            ? ShipmentJourneyStepState.pending
            : i < currentIndex
                ? ShipmentJourneyStepState.done
                : i == currentIndex
                    ? ShipmentJourneyStepState.current
                    : ShipmentJourneyStepState.pending,
        note: rawStatus == 'awaiting_delivery' &&
                stages[i] == ShipmentJourneyStage.atDestinationBranch
            ? l10n.stAwaitingDelivery
            : null,
      ),
  ];
}

/// Whether the shipment is still with the user: only `pending`
/// allows the customer CRUD actions (spec §3.1).
bool shipmentIsWithCustomer(String rawStatus) => rawStatus == 'pending';

/// Whether the shipment is at a branch: only then may the
/// customer ask to suspend it (spec §3.1).
bool shipmentIsAtBranch(String rawStatus) =>
    rawStatus == 'at_branch' || rawStatus == 'in_warehouse';
