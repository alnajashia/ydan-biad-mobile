import 'package:equatable/equatable.dart';

/// The measured result of a shipment once it is weighed and priced —
/// what the received / delivered success screens display.
/// Weight and price are null until actually weighed / calculated
/// (pre-receipt model) — no sample values are ever shown.
class ShipmentOutcome extends Equatable {
  const ShipmentOutcome({
    this.shipmentId = 12525,
    this.parcelsCount = 3,
    this.totalWeightKg,
    this.finalPriceRial,
    this.branchConfirmationCode = '112248534',
  });

  final int shipmentId;
  final int parcelsCount;
  final double? totalWeightKg;
  final int? finalPriceRial;

  /// رمز تأكيد التسليم للفرع — shown only on the received screen.
  final String branchConfirmationCode;

  String get trackingLabel => '#$shipmentId';

  String get weightLabel => totalWeightKg == null
      ? 'لم يوزن بعد'
      : '${totalWeightKg!.toStringAsFixed(2)} كجم';

  /// The formatted numbers without units, so the UI can attach
  /// its own localized unit (كجم / kg, ريال / YER). Null while
  /// not weighed / not calculated — the UI shows the pending text.
  String? get weightValue => totalWeightKg?.toStringAsFixed(2);
  String? get priceValue =>
      finalPriceRial == null ? null : _grouped(finalPriceRial!);

  String get priceLabel => finalPriceRial == null
      ? 'لم يحسب بعد'
      : '${_grouped(finalPriceRial!)} ريال';

  static String _grouped(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  List<Object?> get props => [
    shipmentId,
    parcelsCount,
    totalWeightKg,
    finalPriceRial,
    branchConfirmationCode,
  ];
}
