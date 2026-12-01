import 'package:equatable/equatable.dart';

/// The measured result of a shipment once it is weighed and priced —
/// what the received / delivered success screens display.
/// Values default to the approved designs' sample shipment #12525.
class ShipmentOutcome extends Equatable {
  const ShipmentOutcome({
    this.shipmentId = 12525,
    this.parcelsCount = 3,
    this.totalWeightKg = 6.80,
    this.finalPriceRial = 4500,
    this.branchConfirmationCode = '112248534',
  });

  final int shipmentId;
  final int parcelsCount;
  final double totalWeightKg;
  final int finalPriceRial;

  /// رمز تأكيد التسليم للفرع — shown only on the received screen.
  final String branchConfirmationCode;

  String get trackingLabel => '#$shipmentId';

  String get weightLabel => '${totalWeightKg.toStringAsFixed(2)} كجم';

  /// The formatted numbers without units, so the UI can attach
  /// its own localized unit (كجم / kg, ريال / YER).
  String get weightValue => totalWeightKg.toStringAsFixed(2);
  String get priceValue => _grouped(finalPriceRial);

  String get priceLabel => '${_grouped(finalPriceRial)} ريال';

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
