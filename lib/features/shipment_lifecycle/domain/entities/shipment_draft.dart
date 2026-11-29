import 'package:equatable/equatable.dart';

/// نوع الطرد — the design's tiles repeat «مستندات»; the middle tiles
/// below are the sensible categories substituted for the duplicates.
enum ParcelType {
  documents('مستندات'),
  parcel('طرد عام'),
  electronics('إلكترونيات'),
  other('أخرى');

  const ParcelType(this.label);
  final String label;
}

/// كيف يُستلم الطرد من المرسل (الخطوة 3).
enum PickupMethod {
  anotherAddress('عنوان آخر', 'من العنوان'),
  savedAddress('استخدام عنواني المسجل', 'من عنواني المسجل'),
  dropOffAtBranch('سأسلم الطرد للفرع', 'التسليم للفرع');

  const PickupMethod(this.label, this.reviewLabel);
  final String label;

  /// How the choice reads on the review step.
  final String reviewLabel;
}

/// الفترة الزمنية المناسبة للاستلام (الخطوة 3).
enum PickupTimeSlot {
  morning('8 ص - 12 م'),
  afternoon('2 م - 4 م');

  const PickupTimeSlot(this.label);
  final String label;
}

/// كل ما يجمعه معالج «طلب شحنة جديدة» عبر خطواته الأربع.
/// There is no shipments API in the ydan-biad backend yet — this draft
/// is the feature's complete local model, ready to serialize when the
/// endpoint exists.
class ShipmentDraft extends Equatable {
  const ShipmentDraft({
    this.recipientName = 'محمد عبدالله عبدالمطلب',
    this.recipientPhone = '',
    this.recipientAltPhone = '',
    this.pickupBranch = 'فرع تعز - المدينة',
    this.parcelType = ParcelType.documents,
    this.parcelDescription = '',
    this.itemCount = 1,
    this.isFragile = true,
    this.hasChemicals = false,
    this.pickupMethod = PickupMethod.anotherAddress,
    this.pickupPerson = 'محمد عبدالله عبدالمطلب',
    this.pickupAddress = '',
    this.pickupLatitude,
    this.pickupLongitude,
    this.pickupDate,
    this.pickupSlot = PickupTimeSlot.afternoon,
    this.pickupNote = '',
  });

  // Step 1 — recipient
  final String recipientName;
  final String recipientPhone;
  final String recipientAltPhone;
  final String pickupBranch;

  // Step 2 — shipment details
  final ParcelType parcelType;
  final String parcelDescription;
  final int itemCount;
  final bool isFragile;
  final bool hasChemicals;

  // Step 3 — pickup & appointment
  final PickupMethod pickupMethod;
  final String pickupPerson;
  final String pickupAddress;
  final double? pickupLatitude;
  final double? pickupLongitude;
  final DateTime? pickupDate;
  final PickupTimeSlot pickupSlot;
  final String pickupNote;

  /// Governorate shown on the review step, derived from the branch.
  String get governorate {
    final parts = pickupBranch.replaceFirst('فرع ', '').split(' - ');
    return parts.isEmpty ? pickupBranch : parts.first;
  }

  ShipmentDraft copyWith({
    String? recipientName,
    String? recipientPhone,
    String? recipientAltPhone,
    String? pickupBranch,
    ParcelType? parcelType,
    String? parcelDescription,
    int? itemCount,
    bool? isFragile,
    bool? hasChemicals,
    PickupMethod? pickupMethod,
    String? pickupPerson,
    String? pickupAddress,
    double? pickupLatitude,
    double? pickupLongitude,
    DateTime? pickupDate,
    PickupTimeSlot? pickupSlot,
    String? pickupNote,
  }) {
    return ShipmentDraft(
      recipientName: recipientName ?? this.recipientName,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      recipientAltPhone: recipientAltPhone ?? this.recipientAltPhone,
      pickupBranch: pickupBranch ?? this.pickupBranch,
      parcelType: parcelType ?? this.parcelType,
      parcelDescription: parcelDescription ?? this.parcelDescription,
      itemCount: itemCount ?? this.itemCount,
      isFragile: isFragile ?? this.isFragile,
      hasChemicals: hasChemicals ?? this.hasChemicals,
      pickupMethod: pickupMethod ?? this.pickupMethod,
      pickupPerson: pickupPerson ?? this.pickupPerson,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupLatitude: pickupLatitude ?? this.pickupLatitude,
      pickupLongitude: pickupLongitude ?? this.pickupLongitude,
      pickupDate: pickupDate ?? this.pickupDate,
      pickupSlot: pickupSlot ?? this.pickupSlot,
      pickupNote: pickupNote ?? this.pickupNote,
    );
  }

  @override
  List<Object?> get props => [
    recipientName,
    recipientPhone,
    recipientAltPhone,
    pickupBranch,
    parcelType,
    parcelDescription,
    itemCount,
    isFragile,
    hasChemicals,
    pickupMethod,
    pickupPerson,
    pickupAddress,
    pickupLatitude,
    pickupLongitude,
    pickupDate,
    pickupSlot,
    pickupNote,
  ];
}
