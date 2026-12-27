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

  /// Home pickup: a courier comes to the sender, so the shipment
  /// needs a pickup city/district (which branches see it in the
  /// assignment queue) and a pickup date. Branch dropoff needs
  /// none of that — the sender goes to any branch himself.
  bool get isHomePickup => this != PickupMethod.dropOffAtBranch;
}

/// كل ما يجمعه معالج «طلب شحنة جديدة» عبر خطواته الأربع.
/// Text fields start EMPTY — the designs' sample names are hints
/// (placeholders), never prefilled values.
class ShipmentDraft extends Equatable {
  const ShipmentDraft({
    this.recipientName = '',
    this.recipientPhone = '',
    this.recipientAltPhone = '',
    // No default delivery branch: «فرع التسليم» is mandatory and
    // the customer must choose it himself (Ahmed, 2026-12-27) —
    // a prefilled branch would silently decide the destination.
    this.pickupBranch = '',
    this.pickupBranchId,
    this.parcels = const [Parcel(id: 1)],
    this.pickupMethod = PickupMethod.anotherAddress,
    this.pickupPerson = '',
    this.pickupAddress = '',
    this.pickupCityId,
    this.pickupDistrictId,
    this.pickupCityName,
    this.pickupDistrictName,
    this.registeredCityId,
    this.registeredDistrictId,
    this.registeredCityName,
    this.pickupLatitude,
    this.pickupLongitude,
    this.pickupAreaName,
    this.pickupDate,
    this.pickupNote = '',
  });

  // Step 1 — recipient
  final String recipientName;
  final String recipientPhone;
  final String recipientAltPhone;

  /// The branch the recipient collects from («فرع التسليم»),
  /// from the live branches list — sent as `receiver_branch_id`
  /// (and as the `pickup_branch` name for compatibility). It is
  /// NOT the sender branch: `sender_branch_id` is assigned only
  /// when a branch employee confirms receipt of the shipment.
  final String pickupBranch;
  final int? pickupBranchId;

  // Step 2 — one or more parcels
  final List<Parcel> parcels;

  // Step 3 — pickup & appointment
  final PickupMethod pickupMethod;
  final String pickupPerson;
  final String pickupAddress;

  /// Another-address pickup city/district (catalog ids + names):
  /// required for that method — they decide which branches see
  /// the shipment in the assignment queue and price the pickup.
  /// The map picker may suggest them; the dropdown choice is
  /// authoritative.
  final int? pickupCityId;
  final int? pickupDistrictId;
  final String? pickupCityName;
  final String? pickupDistrictName;

  /// The sender's registered city/district (from his profile):
  /// the pickup location for the saved-address method and the
  /// source city priced for branch dropoff.
  final int? registeredCityId;
  final int? registeredDistrictId;
  final String? registeredCityName;

  final double? pickupLatitude;
  final double? pickupLongitude;

  /// The picked location's area name (reverse-geocoded), shown
  /// to the user instead of raw coordinates.
  final String? pickupAreaName;

  /// Pickup date — home-pickup methods only; branch dropoff has
  /// no appointment. There is no time slot: the system has one
  /// period only (Ahmed, 2026-12-16).
  final DateTime? pickupDate;
  final String pickupNote;

  int get totalParcels => parcels.length;

  int get totalItems => parcels.fold(0, (sum, p) => sum + p.itemCount);

  /// Governorate shown on the review step, derived from the branch.
  String get governorate {
    final parts = pickupBranch.replaceFirst('فرع ', '').split(' - ');
    return parts.isEmpty ? pickupBranch : parts.first;
  }

  /// Source city the transport price is calculated from: the
  /// another-address city, otherwise the sender's registered city
  /// (saved-address pickup and branch dropoff alike).
  String? get sourceCityName => pickupMethod == PickupMethod.anotherAddress
      ? pickupCityName
      : registeredCityName;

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
    int? pickupCityId,
    int? pickupDistrictId,
    String? pickupCityName,
    String? pickupDistrictName,
    bool clearPickupDistrict = false,
    int? registeredCityId,
    int? registeredDistrictId,
    String? registeredCityName,
    double? pickupLatitude,
    double? pickupLongitude,
    String? pickupAreaName,
    bool clearPickupAreaName = false,
    DateTime? pickupDate,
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
      pickupCityId: pickupCityId ?? this.pickupCityId,
      pickupDistrictId: clearPickupDistrict
          ? null
          : pickupDistrictId ?? this.pickupDistrictId,
      pickupCityName: pickupCityName ?? this.pickupCityName,
      pickupDistrictName: clearPickupDistrict
          ? null
          : pickupDistrictName ?? this.pickupDistrictName,
      registeredCityId: registeredCityId ?? this.registeredCityId,
      registeredDistrictId: registeredDistrictId ?? this.registeredDistrictId,
      registeredCityName: registeredCityName ?? this.registeredCityName,
      pickupLatitude: pickupLatitude ?? this.pickupLatitude,
      pickupLongitude: pickupLongitude ?? this.pickupLongitude,
      pickupAreaName: clearPickupAreaName
          ? null
          : pickupAreaName ?? this.pickupAreaName,
      pickupDate: pickupDate ?? this.pickupDate,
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
    pickupCityId,
    pickupDistrictId,
    pickupCityName,
    pickupDistrictName,
    registeredCityId,
    registeredDistrictId,
    registeredCityName,
    pickupLatitude,
    pickupLongitude,
    pickupAreaName,
    pickupDate,
    pickupNote,
  ];
}
