import '../../../l10n/app_localizations.dart';
import '../domain/entities/shipment_draft.dart';

/// Localized display labels for the wizard's domain enums. The
/// enums keep their Arabic labels as data (they are also used in
/// tests and persistence); the UI reads these instead so English
/// mode shows English.
extension ParcelTypeLabel on ParcelType {
  String labelFor(AppLocalizations l10n) => switch (this) {
    ParcelType.documents => l10n.ptDocuments,
    ParcelType.parcel => l10n.ptParcel,
    ParcelType.electronics => l10n.ptElectronics,
    ParcelType.clothes => l10n.ptClothes,
    ParcelType.food => l10n.ptFood,
    ParcelType.medicine => l10n.ptMedicine,
    ParcelType.books => l10n.ptBooks,
    ParcelType.cosmetics => l10n.ptCosmetics,
    ParcelType.toys => l10n.ptToys,
    ParcelType.furniture => l10n.ptFurniture,
    ParcelType.other => l10n.ptOther,
  };
}

extension PickupMethodLabel on PickupMethod {
  /// The option text on step 3.
  String labelFor(AppLocalizations l10n) => switch (this) {
    PickupMethod.anotherAddress => l10n.pmAnotherAddress,
    PickupMethod.savedAddress => l10n.pmRegisteredDesc,
    PickupMethod.dropOffAtBranch => l10n.pmBranchDesc,
  };

  /// How the choice reads on the review step.
  String reviewLabelFor(AppLocalizations l10n) => switch (this) {
    PickupMethod.anotherAddress => l10n.pmFromAddress,
    PickupMethod.savedAddress => l10n.pmRegistered,
    PickupMethod.dropOffAtBranch => l10n.pmBranch,
  };
}

extension PickupTimeSlotLabel on PickupTimeSlot {
  String labelFor(AppLocalizations l10n) => switch (this) {
    PickupTimeSlot.morning => l10n.slotMorning,
    PickupTimeSlot.afternoon => l10n.slotAfternoon,
  };
}
