import 'package:equatable/equatable.dart';

import '../../../../core/utils/formatters.dart';

/// The measured result of a shipment once it is weighed and priced —
/// what the received / delivered success screens display.
/// Weight and price are null until actually weighed / calculated
/// (pre-receipt model) — no sample values are ever shown: the
/// defaults are empty (no invented tracking number, parcel count or
/// branch code), and zero weight/price reads as not weighed /
/// not calculated yet.
class ShipmentOutcome extends Equatable {
  const ShipmentOutcome({
    this.shipmentId,
    this.trackingNumber,
    this.parcelsCount,
    this.totalWeightKg,
    this.finalPriceRial,
    this.branchConfirmationCode = '',
  });

  /// Internal id for the verify-receipt call — never displayed.
  final int? shipmentId;
  final String? trackingNumber;

  /// Null when unknown — the screens omit the count instead of
  /// inventing one.
  final int? parcelsCount;
  final double? totalWeightKg;
  final double? finalPriceRial;

  /// رمز تأكيد التسليم للفرع — shown only on the received screen,
  /// and only when the backend actually returned one.
  final String branchConfirmationCode;

  /// The shipment's tracking number as issued — never the
  /// database id dressed as one.
  String get trackingLabel => trackingNumber?.trim() ?? '';

  String get weightLabel {
    final value = weightValue;
    return value == null ? 'لم يوزن بعد' : '$value كجم';
  }

  /// The formatted numbers without units, so the UI can attach
  /// its own localized unit (كجم / kg, ريال / YER). Null while
  /// not weighed / not calculated (zero included) — the UI shows
  /// the pending text. Weight is always two decimals.
  String? get weightValue => Formatters.weightValue(totalWeightKg);
  String? get priceValue => Formatters.priceValue(finalPriceRial);

  String get priceLabel {
    final value = priceValue;
    return value == null ? 'لم يحسب بعد' : '$value ريال';
  }

  @override
  List<Object?> get props => [
    shipmentId,
    trackingNumber,
    parcelsCount,
    totalWeightKg,
    finalPriceRial,
    branchConfirmationCode,
  ];
}
