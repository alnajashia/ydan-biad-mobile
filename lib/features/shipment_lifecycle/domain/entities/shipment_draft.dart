import 'package:equatable/equatable.dart';

import 'parcel.dart';

export 'parcel.dart' show ParcelType, Parcel;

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
/// Text fields start EMPTY — the designs' sample names are hints
/// (placeholders), never prefilled values.
/// There is no shipments API in the ydan-biad backend yet — this draft
/// is the feature's complete local model, ready to serialize when the
/// endpoint exists.
class ShipmentDraft extends Equatable {
  const ShipmentDraft({
    this.recipientName = '',
    this.recipientPhone = '',
    this.recipientAltPhone = '',
    this.pickupBranch = 'فرع تعز - المدينة',
    this.pickupBranchId,
    this.parcels = const [Parcel(id: 1)],
    this.pickupMethod = PickupMethod.anotherAddress,
    this.pickupPerson = '',
    this.pickupAddress = '',
    this.pickupLatitude,
    this.pickupLongitude,
    this.pickupAreaName,
    this.pickupDate,
    this.pickupSlot = PickupTimeSlot.afternoon,
    this.pickupNote = '',
  });

  // Step 1 — recipient
  final String recipientName;
  final String recipientPhone;
  final String recipientAltPhone;

  /// The branch the recipient collects from («فرع الاستلام»),
  /// from the live branches list — sent as `receiver_branch_id`
  /// (and as the `pickup_branch` name for compatibility).
  final String pickupBranch;
  final int? pickupBranchId;

  // Step 2 — one or more parcels
  final List<Parcel> parcels;

  // Step 3 — pickup & appointment
  final PickupMethod pickupMethod;
  final String pickupPerson;
  final String pickupAddress;
  final double? pickupLatitude;
  final double? pickupLongitude;

  /// The picked location's area name (reverse-geocoded), shown
  /// to the user instead of raw coordinates.
  final String? pickupAreaName;
  final DateTime? pickupDate;
  final PickupTimeSlot pickupSlot;
  final String pickupNote;

  int get totalParcels => parcels.length;

  int get totalItems => parcels.fold(0, (sum, p) => sum + p.itemCount);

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
    int? pickupBranchId,
    List<Parcel>? parcels,
    PickupMethod? pickupMethod,
    String? pickupPerson,
    String? pickupAddress,
    double? pickupLatitude,
    double? pickupLongitude,
    String? pickupAreaName,
    DateTime? pickupDate,
    PickupTimeSlot? pickupSlot,
    String? pickupNote,
  }) {
    return ShipmentDraft(
      recipientName: recipientName ?? this.recipientName,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      recipientAltPhone: recipientAltPhone ?? this.recipientAltPhone,
      pickupBranch: pickupBranch ?? this.pickupBranch,
      pickupBranchId: pickupBranchId ?? this.pickupBranchId,
      parcels: parcels ?? this.parcels,
      pickupMethod: pickupMethod ?? this.pickupMethod,
      pickupPerson: pickupPerson ?? this.pickupPerson,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupLatitude: pickupLatitude ?? this.pickupLatitude,
      pickupLongitude: pickupLongitude ?? this.pickupLongitude,
      pickupAreaName: pickupAreaName ?? this.pickupAreaName,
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
    pickupBranchId,
    parcels,
    pickupMethod,
    pickupPerson,
    pickupAddress,
    pickupLatitude,
    pickupLongitude,
    pickupAreaName,
    pickupDate,
    pickupSlot,
    pickupNote,
  ];
}
