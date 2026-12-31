import '../../../core/services/reference_payload.dart';
import '../../../l10n/app_localizations.dart';

/// Ahmed's 9 shipment statuses (2026-12-13, STATUS-SPEC) — the
/// backend `ShipmentStatus` values, labels and descriptions in his
/// words verbatim. Seven journey stages plus two exceptions:
///
/// awaiting_pickup   عند المرسل
/// to_source_branch  في طريقها إلى فرع الإرسال
/// at_source_branch  في فرع الإرسال
/// in_transit        في طريقها إلى فرع التسليم
/// at_destination_branch في فرع التسليم
/// out_for_delivery  في طريقها إلى المستلم
/// delivered         تم التسليم
/// cancelled         ملغاة (exception)
/// on_hold           معلقة (exception)
enum ShipmentJourneyStage {
  awaitingPickup('awaiting_pickup'),
  toSourceBranch('to_source_branch'),
  atSourceBranch('at_source_branch'),
  inTransit('in_transit'),
  atDestinationBranch('at_destination_branch'),
  outForDelivery('out_for_delivery'),
  delivered('delivered');

  const ShipmentJourneyStage(this.apiValue);

  final String apiValue;
}

/// All 9 statuses in Ahmed's order (journey, then exceptions) —
/// the status-guide screen renders exactly this list.
const List<String> allShipmentStatuses = [
  'awaiting_pickup',
  'to_source_branch',
  'at_source_branch',
  'in_transit',
  'at_destination_branch',
  'out_for_delivery',
  'delivered',
  'cancelled',
  'on_hold',
];

extension ShipmentJourneyStageLabel on ShipmentJourneyStage {
  String labelFor(AppLocalizations l10n) => shipmentStatusLabel(apiValue, l10n);
}

/// Maps a raw backend status to Ahmed's label. The unified
/// reference payload (`GET /api/reference`, cached offline) is
/// the source; the local l10n map is the fallback before the
/// first fetch and for any status the payload does not carry.
String shipmentStatusLabel(String rawStatus, AppLocalizations l10n) {
  final fromReference = ReferenceStore.current.statusLabel(
    'shipment',
    rawStatus,
    l10n.localeName,
  );
  if (fromReference != null) return fromReference;
  return switch (rawStatus) {
    'awaiting_pickup' => l10n.stAwaitingPickup,
    'to_source_branch' => l10n.stToSourceBranch,
    'at_source_branch' => l10n.stAtSourceBranch,
    'in_transit' => l10n.stInTransit,
    'at_destination_branch' => l10n.stAtDestBranch,
    'out_for_delivery' => l10n.stOutForDelivery,
    'delivered' => l10n.stDelivered,
    'cancelled' => l10n.stCancelled,
    'on_hold' => l10n.stOnHold,
    _ => l10n.stUnknown,
  };
}

/// Ahmed's description of a status (status-guide screen).
String shipmentStatusDescription(String rawStatus, AppLocalizations l10n) =>
    switch (rawStatus) {
      'awaiting_pickup' => l10n.stDescAwaitingPickup,
      'to_source_branch' => l10n.stDescToSourceBranch,
      'at_source_branch' => l10n.stDescAtSourceBranch,
      'in_transit' => l10n.stDescInTransit,
      'at_destination_branch' => l10n.stDescAtDestBranch,
      'out_for_delivery' => l10n.stDescOutForDelivery,
      'delivered' => l10n.stDescDelivered,
      'cancelled' => l10n.stDescCancelled,
      'on_hold' => l10n.stDescOnHold,
      _ => '',
    };

/// One step of the 7-stage timeline on the shipment-details
/// screen, driven purely by the backend status.
class ShipmentJourneyStep {
  const ShipmentJourneyStep({
    required this.stage,
    required this.state,
    this.note,
  });

  final ShipmentJourneyStage stage;
  final ShipmentJourneyStepState state;

  /// Extra note for the current step.
  final String? note;
}

enum ShipmentJourneyStepState { done, current, pending }

/// The 7-stage timeline for a backend status. `cancelled` and
/// `on_hold` sit outside the journey: nothing is current and the
/// caller shows the exception label + description instead.
List<ShipmentJourneyStep> shipmentJourneySteps(
  String rawStatus,
  AppLocalizations l10n,
) {
  final currentIndex = ShipmentJourneyStage.values.indexWhere(
    (s) => s.apiValue == rawStatus,
  );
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
      ),
  ];
}

/// The shipment is still with the sender: only then may he edit,
/// hard-delete or cancel it (Ahmed's delete-vs-cancel rule).
bool shipmentIsWithCustomer(String rawStatus) => rawStatus == 'awaiting_pickup';

/// A cancelled shipment the sender can reactivate himself.
bool shipmentIsCancelled(String rawStatus) => rawStatus == 'cancelled';

/// At the destination branch: home delivery can be requested
/// (or cancelled while it still waits there).
bool shipmentIsAtDestinationBranch(String rawStatus) =>
    rawStatus == 'at_destination_branch';
