import '../../features/notifications/domain/entities/app_notification.dart';
import '../../features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import '../../features/shipment_lifecycle/domain/entities/shipment_outcome.dart';
import '../constants/api_endpoints.dart';
import '../constants/storage_keys.dart';
import '../errors/exceptions.dart';
import '../network/api_client.dart';
import '../network/idempotency.dart';
import '../storage/cache_helper.dart';
import '../utils/app_validators.dart';
import '../utils/arabic_count.dart';
import '../utils/formatters.dart';
import 'reference_models.dart';
import 'reference_payload.dart';

class RemoteTrackingEvent {
  const RemoteTrackingEvent({
    required this.id,
    required this.status,
    required this.title,
    this.description,
    required this.occurredAt,
  });

  final int id;
  final String status;
  final String title;
  final String? description;
  final String occurredAt;

  factory RemoteTrackingEvent.fromJson(Map<String, dynamic> json) =>
      RemoteTrackingEvent(
        id: (json['id'] as num?)?.toInt() ?? 0,
        status: json['status']?.toString() ?? 'awaiting_pickup',
        // Ahmed 2026-12-20: the un-cancel event must read
        // «أقرت الشحنة», not the backend's «ألغي إلغاء الشحنة».
        title: _trackingTitle(json['title']?.toString() ?? ''),
        description: json['description']?.toString(),
        occurredAt: json['occurred_at']?.toString() ?? '',
      );
}

String _trackingTitle(String title) {
  final t = title.trim();
  if (t == 'ألغي إلغاء الشحنة' || t == 'أُلغي إلغاء الشحنة') {
    return 'أقرت الشحنة';
  }
  return title;
}

/// One parcel row of a shipment (`parcels` in ShipmentResource).
class RemoteParcel {
  const RemoteParcel({
    this.typeCode,
    this.description = '',
    this.itemCount = 1,
    this.weight,
    this.isFragile = false,
    this.hasChemicals = false,
  });

  final String? typeCode;
  final String description;
  final int itemCount;

  /// Actual weighed weight — null until courier/branch weighs it.
  final double? weight;
  final bool isFragile;
  final bool hasChemicals;

  factory RemoteParcel.fromJson(Map<String, dynamic> json) => RemoteParcel(
    typeCode: json['type_code']?.toString(),
    description: json['description']?.toString() ?? '',
    itemCount: Formatters.positiveCount(json['item_count']) ?? 1,
    // Decimal column: may arrive as "1.25"; zero means not weighed.
    weight: Formatters.positiveDecimal(json['weight']),
    isFragile: json['is_fragile'] == true,
    hasChemicals: json['has_chemicals'] == true,
  );

  Map<String, dynamic> toUpdateJson() => {
    if (typeCode != null && typeCode!.isNotEmpty)
      'type_code': typeCode
    else
      'type': 'other',
    'description': description,
    'item_count': itemCount,
    // No weight is ever sent by the customer: the actual weight
    // is entered later by the courier / branch employee.
    'is_fragile': isFragile,
    'has_chemicals': hasChemicals,
  };
}

class RemoteShipment {
  const RemoteShipment({
    required this.id,
    required this.trackingNumber,
    required this.status,
    this.statusLabel,
    this.statusDescription,
    required this.recipientName,
    required this.recipientPhone,
    this.recipientAltPhone,
    this.senderBranchId,
    this.receiverBranchId,
    this.receiverBranchDistrictId,
    this.senderBranchName,
    this.receiverBranchName,
    this.pickupBranchName,
    this.pickupMethod,
    this.pickupCityId,
    this.pickupDistrictId,
    this.pickupPerson,
    this.pickupAddress,
    this.pickupAreaName,
    this.pickupLatitude,
    this.pickupLongitude,
    this.notes,
    this.parcels = const [],
    this.totalWeight,
    this.totalPrice,
    this.parcelsCount,
    this.isFavorite = false,
    this.isRecipient = false,
    this.isSender = true,
    this.expectedDeliveryAt,
    this.trackingEvents = const [],
    this.warehouseState,
    this.deliveryAddress,
    this.deliveryFee,
    this.homeDeliveryPrepaidFee,
    this.homeDeliveryPrepaidBySender = false,
    this.homeDeliveryRequestedAt,
    this.scheduleDate,
    this.scheduleSlot,
  });

  final int id;
  final String trackingNumber;
  final String status;

  /// Server-provided Arabic label/description (Ahmed's 9 statuses).
  final String? statusLabel;
  final String? statusDescription;
  final String recipientName;
  final String recipientPhone;
  final String? recipientAltPhone;
  final int? senderBranchId;
  final int? receiverBranchId;

  /// District of the delivery branch, when the backend exposes
  /// it on `receiver_branch` (`district_id` / nested `district`)
  /// — the edit screen's same-district check before the branches
  /// list arrives.
  final int? receiverBranchDistrictId;
  final String? senderBranchName;
  final String? receiverBranchName;
  final String? pickupBranchName;
  final String? pickupMethod;

  /// Pickup city/district ids (assignment-queue location), when
  /// the backend exposes them.
  final int? pickupCityId;
  final int? pickupDistrictId;
  final String? pickupPerson;
  final String? pickupAddress;
  final String? pickupAreaName;

  /// Map point the courier navigates to (null when the sender
  /// never picked one). Parsed and re-sent on edit so editing a
  /// shipment can never silently erase the courier's location.
  final double? pickupLatitude;
  final double? pickupLongitude;
  final String? notes;
  final List<RemoteParcel> parcels;

  /// Null before branch receipt: not weighed / not priced yet.
  /// A stored 0 is normalized to null at parse time, and the
  /// effective getters below guard hand-built instances too.
  final double? totalWeight;
  final double? totalPrice;

  /// Null when the backend did not report a count and no parcel
  /// rows came with the shipment — never fabricated as 0 or 1.
  final int? parcelsCount;
  final bool isFavorite;

  /// Viewer-relative (server): I am this shipment's recipient /
  /// sender. Sender actions hide for a pure recipient.
  final bool isRecipient;
  final bool isSender;
  final String? expectedDeliveryAt;
  final List<RemoteTrackingEvent> trackingEvents;

  /// `not_transferred` / `transferred` (Phase 8 warehouse step).
  final String? warehouseState;

  /// Home-delivery fields (null until requested). [deliveryFee]
  /// is «رسوم التوصيل إلى المنزل» — paid by the recipient,
  /// separate from the shipment price (Ahmed, 2026-12-28).
  final String? deliveryAddress;
  final double? deliveryFee;

  /// Amount the sender prepaid («رسوم التوصيل إلى المنزل»,
  /// included in [totalPrice]); null until weighed/priced.
  final double? homeDeliveryPrepaidFee;

  /// Tracking number for display — never the database id.
  String get displayTrackingNumber => trackingNumber.trim().isNotEmpty
      ? trackingNumber.trim()
      : 'رمز الشحنة غير متوفر بعد';

  /// Sender prepaid «رسوم التوصيل إلى المنزل» at creation/edit:
  /// the recipient's request then costs him 0
  /// («مدفوعة من المرسل»); otherwise he pays the fee himself.
  final bool homeDeliveryPrepaidBySender;
  final String? homeDeliveryRequestedAt;

  /// The pickup schedule, when the backend loaded it.
  final String? scheduleDate;
  final String? scheduleSlot;

  /// Sender branch only exists once the shipment actually
  /// arrives there — before that say so plainly, never invent one.
  String get senderBranchLabel =>
      senderBranchName ?? 'لم تصل إلى فرع الإرسال بعد';

  /// Real total weight: the shipment total when weighed, else
  /// the sum of the weighed parcel weights (courier weighing
  /// fills parcels first), else null = «لم يوزن بعد». Zero is
  /// never a real weight.
  double? get effectiveTotalWeight {
    final total = Formatters.positiveDecimal(totalWeight);
    if (total != null) return total;
    // Parcel sum only when EVERY parcel row is loaded and
    // weighed — a partial sum is never dressed as the total.
    if (parcels.isEmpty) return null;
    if (parcelsCount != null && parcels.length < parcelsCount!) return null;
    var sum = 0.0;
    for (final parcel in parcels) {
      final w = Formatters.positiveDecimal(parcel.weight);
      if (w == null) return null;
      sum += w;
    }
    return sum;
  }

  /// Real total price, or null = «لم يحسب بعد» (zero included).
  double? get effectiveTotalPrice => Formatters.positiveDecimal(totalPrice);

  String get weightLabel {
    final value = Formatters.weightValue(effectiveTotalWeight);
    return value == null ? 'لم يوزن بعد' : '$value كجم';
  }

  String get priceLabel {
    final value = Formatters.priceValue(effectiveTotalPrice);
    return value == null ? 'لم يحسب بعد' : '$value ريال';
  }

  /// «رسوم التوصيل إلى المنزل» once charged, else null (not
  /// requested yet) — never «مجاني» and never 0.
  String? get homeDeliveryFeeLabel {
    if (homeDeliveryPrepaidBySender) {
      final prepaid = Formatters.priceValue(homeDeliveryPrepaidFee);
      return prepaid == null
          ? 'مدفوعة من المرسل'
          : '$prepaid ريال — مدفوعة من المرسل';
    }
    final value = Formatters.priceValue(deliveryFee);
    return value == null ? null : '$value ريال';
  }

  /// Route for list cards. Before branch receipt there is NO
  /// sender branch — never fall back to the pickup address or a
  /// guessed city; say so plainly instead.
  String routeLabelFor(String senderBranchPending) {
    final from = senderBranchName ?? senderBranchPending;
    final to = receiverBranchName ?? pickupBranchName ?? '—';
    return '$from ← $to';
  }

  String get routeLabel => routeLabelFor(senderBranchLabel);

  static String? _formatDeliveryAddress(Object? raw) {
    if (raw == null) return null;
    if (raw is String) return raw.trim().isEmpty ? null : raw.trim();
    if (raw is Map) {
      final parts = <String>[
        if (raw['city'] != null && raw['city'].toString().trim().isNotEmpty)
          raw['city'].toString().trim(),
        if (raw['district'] != null &&
            raw['district'].toString().trim().isNotEmpty)
          raw['district'].toString().trim(),
        if (raw['address_details'] != null &&
            raw['address_details'].toString().trim().isNotEmpty)
          raw['address_details'].toString().trim(),
        if (raw['address_line'] != null &&
            raw['address_line'].toString().trim().isNotEmpty)
          raw['address_line'].toString().trim(),
      ];
      return parts.isEmpty ? null : parts.join(' — ');
    }
    return raw.toString();
  }

  /// Coordinates arrive as numbers or numeric strings
  /// (decimal columns); anything else means "no point picked".
  static double? _asDouble(Object? raw) =>
      raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '');

  factory RemoteShipment.fromJson(Map<String, dynamic> json) {
    final sender = json['sender_branch'];
    final receiver = json['receiver_branch'];
    final rawEvents = json['tracking_events'];
    final events = rawEvents is List
        ? rawEvents
              .whereType<Map>()
              .map(
                (e) =>
                    RemoteTrackingEvent.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : const <RemoteTrackingEvent>[];
    final schedule = json['schedule'];

    final rawParcels = json['parcels'];
    final parcels = rawParcels is List
        ? rawParcels
              .whereType<Map>()
              .map((e) => RemoteParcel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : const <RemoteParcel>[];
    return RemoteShipment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      trackingNumber: json['tracking_number']?.toString().trim() ?? '',
      status: json['status']?.toString() ?? 'awaiting_pickup',
      statusLabel: json['status_label']?.toString(),
      statusDescription: json['status_description']?.toString(),
      recipientName: json['recipient_name']?.toString() ?? '',
      recipientPhone: json['recipient_phone']?.toString() ?? '',
      recipientAltPhone: json['recipient_alt_phone']?.toString(),
      senderBranchId: sender is Map ? (sender['id'] as num?)?.toInt() : null,
      receiverBranchId: receiver is Map
          ? (receiver['id'] as num?)?.toInt()
          : null,
      receiverBranchDistrictId: receiver is Map
          ? (receiver['district_id'] as num?)?.toInt() ??
                (receiver['district'] is Map
                    ? ((receiver['district'] as Map)['id'] as num?)?.toInt()
                    : null)
          : null,
      senderBranchName: sender is Map ? sender['name']?.toString() : null,
      receiverBranchName: receiver is Map ? receiver['name']?.toString() : null,
      pickupBranchName: json['pickup_branch_name']?.toString(),
      pickupMethod: json['pickup_method']?.toString(),
      pickupCityId: (json['pickup_city_id'] as num?)?.toInt(),
      pickupDistrictId: (json['pickup_district_id'] as num?)?.toInt(),
      pickupPerson: json['pickup_person']?.toString(),
      pickupAddress: json['pickup_address']?.toString(),
      pickupAreaName: json['pickup_area_name']?.toString(),
      pickupLatitude: _asDouble(json['pickup_latitude']),
      pickupLongitude: _asDouble(json['pickup_longitude']),
      notes: json['notes']?.toString(),
      parcels: parcels,
      // Decimal columns may arrive as strings ("2.50"); zero
      // means not weighed / not calculated yet.
      totalWeight: Formatters.positiveDecimal(json['total_weight']),
      totalPrice: Formatters.positiveDecimal(json['total_price']),
      parcelsCount:
          Formatters.positiveCount(json['parcels_count']) ??
          (parcels.isEmpty ? null : parcels.length),
      isFavorite: json['is_favorite'] == true,
      isRecipient: json['is_recipient'] == true,
      isSender: json['is_sender'] != false,
      expectedDeliveryAt: json['expected_delivery_at']?.toString(),
      trackingEvents: events,
      warehouseState: json['warehouse_state']?.toString(),
      deliveryAddress: _formatDeliveryAddress(json['delivery_address']),
      // home_delivery_fee is the charged amount under its own
      // name; delivery_fee is the same column's older alias.
      deliveryFee: Formatters.positiveDecimal(
        json['home_delivery_fee'] ?? json['delivery_fee'],
      ),
      homeDeliveryPrepaidFee: Formatters.positiveDecimal(
        json['home_delivery_prepaid_fee'],
      ),
      homeDeliveryPrepaidBySender:
          json['sender_pays_home_delivery'] == true ||
          json['home_delivery_paid_by_sender'] == true ||
          json['delivery_fee_prepaid_by_sender'] == true ||
          json['home_delivery_prepaid'] == true,
      homeDeliveryRequestedAt: json['home_delivery_requested_at']?.toString(),
      scheduleDate: schedule is Map
          ? schedule['scheduled_date']?.toString()
          : null,
      scheduleSlot: schedule is Map ? schedule['time_slot']?.toString() : null,
    );
  }
}

class CustomerDashboardData {
  const CustomerDashboardData({
    required this.inTransit,
    required this.atBranch,
    required this.delivered,
    required this.pending,
    required this.unreadNotifications,
    required this.latestShipments,
  });

  final int inTransit;
  final int atBranch;
  final int delivered;
  final int pending;
  final int unreadNotifications;
  final List<RemoteShipment> latestShipments;

  factory CustomerDashboardData.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'] as Map)
        : const <String, dynamic>{};
    final rawLatest = json['latest_shipments'];
    final latest = rawLatest is List
        ? rawLatest
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .where((e) => e['deleted_at'] == null)
              .map(RemoteShipment.fromJson)
              .toList()
        : const <RemoteShipment>[];
    int stat(String key) => (stats[key] as num?)?.toInt() ?? 0;
    return CustomerDashboardData(
      inTransit:
          stat('in_transit') +
          stat('to_source_branch') +
          stat('out_for_delivery'),
      atBranch: stat('at_source_branch') + stat('at_destination_branch'),
      delivered: stat('delivered'),
      pending: stat('awaiting_pickup'),
      unreadNotifications: (json['unread_notifications'] as num?)?.toInt() ?? 0,
      latestShipments: latest,
    );
  }
}

class CustomerShipmentsPage {
  const CustomerShipmentsPage({required this.shipments, required this.counts});

  final List<RemoteShipment> shipments;
  final Map<String, int> counts;
}

/// The customer's one saved address (`/api/customer/addresses`). The street line
/// (`addressLine`) is free text; the city/district are foreign keys
/// only — names are resolved from the reference catalog by id
/// (falling back to the stable codes), never stored as strings.
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    this.cityId,
    this.districtId,
    this.cityCode,
    this.districtCode,
    this.cityNameFromApi,
    this.districtNameFromApi,
    required this.addressLine,
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });

  final int id;
  final String label;
  final int? cityId;
  final int? districtId;

  final String? cityCode;
  final String? districtCode;

  /// Names as sent by the API (nested `city`/`district` objects
  /// or flat `city_name`/`district_name`), when present.
  final String? cityNameFromApi;
  final String? districtNameFromApi;
  final String addressLine;

  /// Map point of the home address, when the customer picked
  /// one — the courier's pin for saved-address pickup.
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  /// Full human address: city - district - neighbourhood/street
  /// line, e.g. «تعز - المعافر - حي الجمهوري، شارع 26». Parts the
  /// data does not have are omitted, never shown as raw ids.
  String fullAddress(List<ReferenceCity> cities) {
    final parts = <String>[
      ?cityName(cities),
      ?districtName(cities),
      if (addressLine.trim().isNotEmpty) addressLine.trim(),
    ];
    // De-duplicate while keeping order (address_line sometimes
    // repeats the city/district names).
    final seen = <String>{};
    return parts.where(seen.add).join(' - ');
  }

  String? cityName(List<ReferenceCity> cities) {
    if (cityNameFromApi != null && cityNameFromApi!.trim().isNotEmpty) {
      return cityNameFromApi!.trim();
    }
    for (final c in cities) {
      if (c.id == cityId) return c.nameAr;
    }
    if (cityCode != null) {
      for (final c in cities) {
        if (c.code == cityCode) return c.nameAr;
      }
    }
    return null;
  }

  String? districtName(List<ReferenceCity> cities) {
    if (districtNameFromApi != null && districtNameFromApi!.trim().isNotEmpty) {
      return districtNameFromApi!.trim();
    }
    for (final c in cities) {
      for (final d in c.districts) {
        if (d.id == districtId) return d.nameAr;
      }
    }
    if (districtCode != null) {
      for (final c in cities) {
        for (final d in c.districts) {
          if (d.code == districtCode) return d.nameAr;
        }
      }
    }
    return null;
  }

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    String? nestedName(Object? rel, String? flat) {
      if (flat != null && flat.trim().isNotEmpty) return flat;
      if (rel is Map) {
        for (final k in ['name_ar', 'name', 'name_en']) {
          final v = rel[k]?.toString();
          if (v != null && v.trim().isNotEmpty) return v;
        }
      }
      return null;
    }

    return SavedAddress(
      id: (json['id'] as num?)?.toInt() ?? 0,
      label: json['label']?.toString() ?? 'المنزل',
      cityId: (json['city_id'] as num?)?.toInt(),
      districtId: (json['district_id'] as num?)?.toInt(),
      cityCode: json['city_code']?.toString(),
      districtCode: json['district_code']?.toString(),
      cityNameFromApi: nestedName(json['city'], json['city_name']?.toString()),
      districtNameFromApi: nestedName(
        json['district'],
        json['district_name']?.toString(),
      ),
      addressLine:
          json['address_line']?.toString() ?? json['address']?.toString() ?? '',
      latitude: RemoteShipment._asDouble(json['latitude']),
      longitude: RemoteShipment._asDouble(json['longitude']),
      isDefault: json['is_default'] == true,
    );
  }
}

/// The customer's latest account-edit request
/// (`GET /customer/account-edit-requests/mine`). Personal data
/// is never changed directly: the admin approves (the profile
/// then carries the new values) or rejects with a reason.
class AccountEditRequest {
  const AccountEditRequest({
    this.id,
    required this.status,
    this.rejectionReason,
    this.name,
    this.phone,
    this.gender,
    this.identityType,
    this.identityNumber,
    this.identityExpiryDate,
    this.cityId,
    this.districtId,
    this.changes = const [],
    this.createdAt,
    this.reviewedAt,
  });

  final int? id;

  /// `pending` / `approved` / `rejected` (server values).
  final String status;
  final String? rejectionReason;
  final String? name;
  final String? phone;
  final String? gender;
  final String? identityType;
  final String? identityNumber;
  final String? identityExpiryDate;
  final int? cityId;
  final int? districtId;

  /// Field-by-field old → new list from the backend snapshot
  /// (`changes` in the resource), shown in the request record.
  final List<AccountEditChange> changes;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  factory AccountEditRequest.fromJson(Map<String, dynamic> json) {
    String? text(Object? v) {
      final s = v?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return AccountEditRequest(
      id: (json['id'] as num?)?.toInt(),
      status: json['status']?.toString() ?? 'pending',
      rejectionReason: text(
        json['rejection_reason'] ?? json['reject_reason'] ?? json['reason'],
      ),
      name: text(json['name'] ?? json['full_name']),
      phone: text(json['phone']),
      gender: text(json['gender']),
      identityType: text(json['identity_type']),
      identityNumber: text(json['identity_number']),
      identityExpiryDate: text(json['identity_expiry_date']),
      cityId: (json['city_id'] as num?)?.toInt(),
      districtId: (json['district_id'] as num?)?.toInt(),
      changes: [
        for (final c in (json['changes'] as List? ?? const []))
          if (c is Map)
            AccountEditChange.fromJson(Map<String, dynamic>.from(c)),
      ],
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      reviewedAt: DateTime.tryParse(json['reviewed_at']?.toString() ?? ''),
    );
  }
}

/// One changed field in an account-edit request: old → new.
class AccountEditChange {
  const AccountEditChange({
    required this.field,
    this.labelAr,
    this.oldValue,
    this.newValue,
    this.oldName,
    this.newName,
  });

  final String field;
  final String? labelAr;
  final String? oldValue;
  final String? newValue;

  /// City/district display names (ids alone mean nothing).
  final String? oldName;
  final String? newName;

  factory AccountEditChange.fromJson(Map<String, dynamic> json) {
    String? text(Object? v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    return AccountEditChange(
      field: json['field']?.toString() ?? '',
      labelAr: text(json['label_ar']),
      oldValue: text(json['old']),
      newValue: text(json['new']),
      oldName: text(json['old_name']),
      newName: text(json['new_name']),
    );
  }
}

/// Unified customer API service wired to `ydan-biad-backend`.
/// One suggestion/report the customer sent to the admin.
class CustomerSuggestion {
  const CustomerSuggestion({
    required this.id,
    required this.category,
    required this.message,
    required this.status,
    this.createdAt,
  });

  final int id;

  /// `suggestion` or `report`.
  final String category;
  final String message;

  /// `new` until the admin reads it, then `read`.
  final String status;
  final DateTime? createdAt;

  bool get isRead => status == 'read';

  factory CustomerSuggestion.fromJson(Map<String, dynamic> json) =>
      CustomerSuggestion(
        id: (json['id'] as num?)?.toInt() ?? 0,
        category: switch (json['category']?.toString()) {
          'بلاغ' || 'شكوى' || 'report' => 'report',
          _ => 'suggestion',
        },
        message: json['message']?.toString() ?? '',
        status: json['status']?.toString() ?? 'new',
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      );
}

class CustomerApiService {
  CustomerApiService(this._client, [this._cache]);

  final ApiClient _client;

  /// `Idempotency-Key` per creation submission (create shipment,
  /// save address, parcel-type request, home-delivery request):
  /// reused only when retrying the same submission, never after
  /// a success or a payload change.
  final SubmissionIdempotency _idempotency = SubmissionIdempotency();

  /// Optional local cache (SharedPreferences via [CacheHelper]):
  /// notifications, shipping prices and reference lists are kept
  /// on-device per the spec, and served only as a fallback when
  /// the live call fails — the server stays the source of truth.
  final CacheHelper? _cache;

  // --- Reference data (live only; cached as offline fallback) ---
  //
  // The backend sends no ETag/version for reference lists
  // (verified live 2026-12-21: Cache-Control: no-cache, no ETag),
  // so freshness is: short in-memory TTL + in-flight de-duplication
  // for ordinary reads, and a cache-busting forced refresh when a
  // screen/step is (re)entered or the app resumes. No polling.

  static const referenceTtl = Duration(seconds: 60);

  final Map<String, (DateTime, Object)> _referenceMemory = {};
  final Map<String, Future<Object>> _referenceInFlight = {};

  Future<List<T>> _reference<T>(
    String kind,
    String endpoint,
    String cacheKey,
    T Function(Map<String, dynamic>) fromJson,
    Map<String, dynamic> Function(T) toJson, {
    bool forceRefresh = false,
  }) async {
    final hit = _referenceMemory[kind];
    if (!forceRefresh &&
        hit != null &&
        DateTime.now().difference(hit.$1) < referenceTtl) {
      return hit.$2 as List<T>;
    }
    final running = _referenceInFlight[kind];
    if (running != null) return (await running) as List<T>;
    final future = () async {
      final raw = await _client.get(
        endpoint,
        public: true,
        // Cache-buster: a branch/type/price the admin just added
        // must appear on the next refresh, never a stale copy.
        queryParameters: {'_': DateTime.now().millisecondsSinceEpoch},
      );
      final items = _dataList(
        raw,
      ).map((e) => fromJson(Map<String, dynamic>.from(e))).toList();
      _referenceMemory[kind] = (DateTime.now(), items);
      await _cacheList(cacheKey, items.map(toJson));
      return items as Object;
    }();
    _referenceInFlight[kind] = future;
    try {
      return (await future) as List<T>;
    } finally {
      _referenceInFlight.remove(kind);
    }
  }

  Future<List<ReferenceCity>> getCities({bool forceRefresh = false}) =>
      _reference(
        'cities',
        ApiEndpoints.refCities,
        StorageKeys.cachedCities,
        ReferenceCity.fromJson,
        (c) => c.toJson(),
        forceRefresh: forceRefresh,
      );

  Future<List<ReferenceCity>> getCachedCities() async =>
      _cachedList(StorageKeys.cachedCities, (m) => ReferenceCity.fromJson(m));

  Future<List<ReferenceBranch>> getBranches({bool forceRefresh = false}) =>
      _reference(
        'branches',
        ApiEndpoints.refBranches,
        StorageKeys.cachedBranches,
        ReferenceBranch.fromJson,
        (b) => b.toJson(),
        forceRefresh: forceRefresh,
      );

  Future<List<ReferenceBranch>> getCachedBranches() async => _cachedList(
    StorageKeys.cachedBranches,
    (m) => ReferenceBranch.fromJson(m),
  );

  /// Shipping prices from the `shipping_prices` table — the only
  /// source the prices page renders. Falls back to the cached copy
  /// when offline; never to hard-coded numbers.
  Future<List<ShippingPriceRow>> getPrices({bool forceRefresh = false}) =>
      _reference(
        'prices',
        ApiEndpoints.refPrices,
        StorageKeys.cachedPrices,
        ShippingPriceRow.fromJson,
        (p) => p.toJson(),
        forceRefresh: forceRefresh,
      );

  Future<List<ShippingPriceRow>> getCachedPrices() async => _cachedList(
    StorageKeys.cachedPrices,
    (m) => ShippingPriceRow.fromJson(m),
  );

  Future<List<ParcelTypeRef>> getParcelTypes({bool forceRefresh = false}) =>
      _reference(
        'parcel-types',
        ApiEndpoints.refParcelTypes,
        StorageKeys.cachedParcelTypes,
        ParcelTypeRef.fromJson,
        (t) => t.toJson(),
        forceRefresh: forceRefresh,
      );

  Future<List<ParcelTypeRef>> getCachedParcelTypes() async => _cachedList(
    StorageKeys.cachedParcelTypes,
    (m) => ParcelTypeRef.fromJson(m),
  );

  /// Reference rows (cities, branches, prices, parcel types) are
  /// soft-deleted on the server: a deleted row must never reach a
  /// picker/list again, even if a payload or an old cached copy
  /// still carries it with `deleted_at` set.
  static bool _isDeletedRow(Map<String, dynamic> row) =>
      row['deleted_at'] != null;

  List<Map<String, dynamic>> _dataList(Object? raw) {
    final map = _asMap(raw);
    final list = map['data'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) => !_isDeletedRow(e))
        .toList();
  }

  Future<void> _cacheList(
    String key,
    Iterable<Map<String, dynamic>> items,
  ) async {
    final cache = _cache;
    if (cache == null) return;
    try {
      await cache.setJson(key, {'items': items.toList()});
    } catch (_) {
      // A failed cache write must never fail the live call.
    }
  }

  Future<List<T>> _cachedList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final cache = _cache;
    if (cache == null) return const [];
    final stored = cache.getJson(key);
    final items = stored?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) => !_isDeletedRow(e))
        .map(fromJson)
        .toList();
  }

  // --- Offline read cache ---
  //
  // The last successful live response of each account read is
  // kept on-device. When the network fails (no connection /
  // timeout) the cached copy is served and the shell shows the
  // stale notice («غير متصل بالإنترنت — تُعرض آخر بيانات
  // محفوظة»). Server refusals (401/403/422/…) are never masked
  // by cache. Mutations are online-only (gated in
  // DioApiClient) and invalidate these caches, so a change made
  // online can never reappear as stale data offline.

  bool _isOffline(Object error) =>
      error is NoInternetException || error is RequestTimeoutException;

  Future<T> _readCached<T>(
    String key,
    String slot,
    Future<Object?> Function() fetch,
    T Function(Object? raw) parse,
  ) async {
    try {
      final raw = await fetch();
      await _storeRaw(key, slot, raw);
      OfflineState.clearStale();
      return parse(raw);
    } catch (error) {
      if (!_isOffline(error)) rethrow;
      final cached = _loadRaw(key, slot);
      if (cached == null) rethrow;
      OfflineState.markStale();
      return parse(cached);
    }
  }

  Future<void> _storeRaw(String key, String slot, Object? raw) async {
    final cache = _cache;
    if (cache == null || raw == null) return;
    try {
      final stored = cache.getJson(key) ?? <String, dynamic>{};
      stored[slot] = {
        'fetched_at': DateTime.now().toIso8601String(),
        'data': raw,
      };
      await cache.setJson(key, stored);
    } catch (_) {
      // A failed cache write must never fail the live call.
    }
  }

  Object? _loadRaw(String key, String slot) {
    final stored = _cache?.getJson(key);
    final entry = stored?[slot];
    if (entry is Map) return entry['data'];
    return null;
  }

  Future<void> _invalidate(List<String> keys) async {
    final cache = _cache;
    if (cache == null) return;
    for (final key in keys) {
      try {
        await cache.remove(key);
      } catch (_) {}
    }
  }

  Future<void> _invalidateShipments() => _invalidate(const [
    StorageKeys.cachedShipments,
    StorageKeys.cachedShipmentDetails,
    StorageKeys.cachedDashboard,
  ]);

  /// Clears every account-data cache (logout / session end).
  Future<void> clearCustomerCache() =>
      _invalidate(StorageKeys.customerDataCaches);

  // --- Phase 8: recipient lookup + parcel-type requests ---

  /// `GET /customer/recipients/search?phone=` — returns the
  /// registered customer, or null when the phone is not registered
  /// (the backend answers 404; that is a normal outcome here, not
  /// an error to surface).
  Future<RecipientResult?> searchRecipient(String phone) async {
    final normalized =
        AppValidators.normalizeYemeniPhone(phone) ?? phone.trim();
    try {
      final raw = await _client.get(
        ApiEndpoints.recipientSearch,
        queryParameters: {'phone': normalized},
      );
      final map = _asMap(raw);
      final recipient = map['recipient'];
      if (recipient is! Map) return null;
      return RecipientResult.fromJson(Map<String, dynamic>.from(recipient));
    } on NotFoundException {
      return null;
    }
  }

  /// `POST /customer/parcel-types/request` — asks the admin to add
  /// a new parcel type; an approved name appears in the reference
  /// list on the next load. A duplicate pending request is a 422
  /// surfaced by the caller.
  Future<void> requestParcelType({
    required String requestedName,
    String? description,
  }) async {
    final data = {
      'requested_name': requestedName.trim(),
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
    };
    await _client.post(
      ApiEndpoints.parcelTypeRequest,
      data: data,
      idempotencyKey: _idempotency.keyFor('parcel-type-request', data),
    );
    _idempotency.complete('parcel-type-request');
  }

  /// `GET /branches/{id}/available-dates?days=14` — open dates only;
  /// holidays and closed working days are excluded server-side.
  Future<List<AvailableDate>> getAvailableDates(
    int branchId, {
    int days = 14,
  }) async {
    final raw = await _client.get(
      ApiEndpoints.branchAvailableDates(branchId),
      queryParameters: {'days': days},
    );
    final map = _asMap(raw);
    final list = map['dates'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => AvailableDate.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  // --- Profile / shipments ---

  Future<CustomerProfile> getProfile() => _readCached(
    StorageKeys.cachedProfile,
    'main',
    () => _client.get(ApiEndpoints.customerProfile),
    (raw) => CustomerProfile.fromJson(_asMap(raw)),
  );

  Future<RemoteShipment> getShipment(int shipmentId) => _readCached(
    StorageKeys.cachedShipmentDetails,
    'id:$shipmentId',
    () => _client.get(ApiEndpoints.customerShipmentById(shipmentId)),
    (raw) {
      final map = _asMap(raw);
      final shipmentMap = map['shipment'] is Map
          ? Map<String, dynamic>.from(map['shipment'] as Map)
          : map;
      return RemoteShipment.fromJson(shipmentMap);
    },
  );

  /// Home delivery on a shipment at the destination branch.
  /// Either a saved address (`addressId`) or a free-form address
  /// (`cityId` + `districtId` + `addressDetails`), per
  /// `RequestHomeDeliveryRequest`.
  Future<RemoteShipment> requestHomeDelivery({
    required int shipmentId,
    int? addressId,
    int? cityId,
    int? districtId,
    String? addressDetails,
  }) async {
    final data = <String, dynamic>{};
    if (addressId != null) data['address_id'] = addressId;
    if (cityId != null) data['city_id'] = cityId;
    if (districtId != null) data['district_id'] = districtId;
    final details = addressDetails?.trim();
    if (details != null && details.isNotEmpty) {
      data['address_details'] = details;
    }
    final scope = 'home-delivery-$shipmentId';
    final raw = await _client.post(
      ApiEndpoints.requestHomeDelivery(shipmentId),
      data: data,
      idempotencyKey: _idempotency.keyFor(scope, data),
    );
    _idempotency.complete(scope);
    final map = _asMap(raw);
    final shipmentMap = map['shipment'] is Map
        ? Map<String, dynamic>.from(map['shipment'] as Map)
        : map;
    await _invalidateShipments();
    return RemoteShipment.fromJson(shipmentMap);
  }

  Future<RemoteShipment> cancelHomeDelivery(int shipmentId) async {
    final raw = await _client.post(ApiEndpoints.cancelHomeDelivery(shipmentId));
    final map = _asMap(raw);
    final shipmentMap = map['shipment'] is Map
        ? Map<String, dynamic>.from(map['shipment'] as Map)
        : map;
    await _invalidateShipments();
    return RemoteShipment.fromJson(shipmentMap);
  }

  /// The pickup OTP the customer hands to the courier. The
  /// create-shipment response does NOT carry it — the backend
  /// writes it into the creation notification only
  /// («رمز التحقق عند الاستلام: 123456» in the notification body),
  /// so this reads the notifications and extracts the code for
  /// [trackingNumber]. Returns null when the notification (or the
  /// code inside it) is not available yet.
  Future<String?> fetchPickupCode(String trackingNumber) async {
    final codes = await fetchShipmentCodes(trackingNumber);
    for (final c in codes) {
      if (c.label.contains('عند الاستلام')) return c.code;
    }
    return null;
  }

  /// Every labelled code the backend sent this customer for
  /// [trackingNumber] (pickup verification, delivery, …),
  /// read from his own notifications — the only place the
  /// backend puts them. Shown copyable on the tracking
  /// screen (Ahmed, 2026-12-30).
  Future<List<NotificationCode>> fetchShipmentCodes(
    String trackingNumber,
  ) async {
    final notifications = await getNotifications();
    final seen = <String>{};
    final result = <NotificationCode>[];
    for (final n in notifications) {
      final matchesShipment =
          n.shipmentTrackingNumber == trackingNumber ||
          n.title.contains(trackingNumber) ||
          n.body.contains(trackingNumber);
      if (!matchesShipment) continue;
      for (final c in n.codes) {
        if (seen.add('${c.label}|${c.code}')) result.add(c);
      }
    }
    return result;
  }

  Future<CustomerDashboardData> getDashboard() => _readCached(
    StorageKeys.cachedDashboard,
    'main',
    () => _client.get(ApiEndpoints.customerDashboard),
    (raw) => CustomerDashboardData.fromJson(_asMap(raw)),
  );

  /// [incoming] lists shipments addressed to my account phone
  /// (registered recipient, `scope=incoming` server-side) instead
  /// of the ones I sent — the recipient must see his incoming
  /// shipments with status and tracking (Ahmed, 2026-12-31).
  Future<CustomerShipmentsPage> getShipments({
    String? status,
    String? query,
    bool favoritesOnly = false,
    bool incoming = false,
  }) async {
    final params = <String, dynamic>{};
    if (incoming) params['scope'] = 'incoming';
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();
    if (favoritesOnly) params['favorites_only'] = true;

    // Every page: the backend paginates (15 by default), so a
    // single fetch silently hid shipments beyond page one while
    // the filter counts still claimed them. The raw rows are
    // cached per filter variant and served offline (stale
    // notice) when the network fails.
    final slot =
        'scope=${incoming ? 'incoming' : 'sent'}|status=${status ?? ''}|q=${query?.trim() ?? ''}|fav=$favoritesOnly';
    return _readCached(
      StorageKeys.cachedShipments,
      slot,
      () async {
        final rows = <Map<String, dynamic>>[];
        final counts = <String, int>{};
        var page = 1;
        while (true) {
          final raw = await _client.get(
            ApiEndpoints.customerShipments,
            queryParameters: {...params, 'per_page': 100, 'page': page},
          );
          final map = _asMap(raw);
          final rawList = map['data'];
          if (rawList is List) {
            rows.addAll(
              rawList.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
            );
          }
          if (page == 1) {
            final rawCounts = map['counts'];
            if (rawCounts is Map) {
              for (final entry in rawCounts.entries) {
                counts[entry.key.toString()] =
                    (entry.value as num?)?.toInt() ?? 0;
              }
            }
          }
          final meta = map['meta'] is Map
              ? Map<String, dynamic>.from(map['meta'] as Map)
              : map;
          final lastPage = (meta['last_page'] as num?)?.toInt() ?? page;
          if (page >= lastPage) break;
          page++;
        }
        return {'data': rows, 'counts': counts};
      },
      (raw) {
        final map = _asMap(raw);
        final rawList = map['data'];
        final shipments = rawList is List
            ? rawList
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  // Shipments are soft-deleted on the server: a
                  // deleted shipment never reappears in a list,
                  // search result or count surface here.
                  .where((e) => !_isDeletedRow(e))
                  .map(RemoteShipment.fromJson)
                  .toList()
            : const <RemoteShipment>[];
        final counts = <String, int>{};
        final rawCounts = map['counts'];
        if (rawCounts is Map) {
          for (final entry in rawCounts.entries) {
            counts[entry.key.toString()] = (entry.value as num?)?.toInt() ?? 0;
          }
        }
        return CustomerShipmentsPage(shipments: shipments, counts: counts);
      },
    );
  }

  Future<RemoteShipment> createShipment(ShipmentDraft draft) async {
    final body = buildCreateShipmentBody(draft);
    final raw = await _client.post(
      ApiEndpoints.customerShipments,
      data: body,
      idempotencyKey: _idempotency.keyFor('create-shipment', body),
    );
    _idempotency.complete('create-shipment');
    await _invalidateShipments();
    final map = _asMap(raw);
    final shipmentMap = map['shipment'] is Map
        ? Map<String, dynamic>.from(map['shipment'] as Map)
        : map;
    return RemoteShipment.fromJson(shipmentMap);
  }

  /// The `POST /customer/shipments` payload for [draft] — split
  /// out so the pickup-assignment contract (no `sender_branch_id`,
  /// no `pickup_slot`, date home-pickup only, pickup city/district
  /// ids) is unit-testable without a network.
  static Map<String, dynamic> buildCreateShipmentBody(ShipmentDraft draft) {
    final pickupMethodApi = switch (draft.pickupMethod) {
      PickupMethod.savedAddress => 'current_address',
      PickupMethod.anotherAddress => 'another_address',
      PickupMethod.dropOffAtBranch => 'branch_dropoff',
    };
    final isHomePickup = draft.pickupMethod.isHomePickup;
    final date =
        draft.pickupDate ?? DateTime.now().add(const Duration(days: 1));
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    // Pickup city/district: the another-address dropdown choice,
    // or the sender's registered ids for saved-address pickup.
    // Branch dropoff sends only the registered city (the priced
    // source city) — no branch is chosen and `sender_branch_id`
    // is never sent: it is assigned when a branch employee
    // confirms receipt.
    final pickupCityId = switch (draft.pickupMethod) {
      PickupMethod.anotherAddress => draft.pickupCityId,
      PickupMethod.savedAddress ||
      PickupMethod.dropOffAtBranch => draft.registeredCityId,
    };
    final pickupDistrictId = switch (draft.pickupMethod) {
      PickupMethod.anotherAddress => draft.pickupDistrictId,
      PickupMethod.savedAddress => draft.registeredDistrictId,
      PickupMethod.dropOffAtBranch => null,
    };

    final body = <String, dynamic>{
      'recipient_name': draft.recipientName.trim(),
      'recipient_phone':
          AppValidators.normalizeYemeniPhone(draft.recipientPhone) ??
          draft.recipientPhone.trim(),
      if (draft.recipientAltPhone.trim().isNotEmpty)
        'recipient_alt_phone':
            AppValidators.normalizeYemeniPhone(draft.recipientAltPhone) ??
            draft.recipientAltPhone.trim(),
      // The branch the recipient collects from (the wizard's
      // «فرع التسليم»): the backend resolves it as the receiver
      // branch, by id when known, by name otherwise.
      if (draft.pickupBranchId != null)
        'receiver_branch_id': draft.pickupBranchId,
      'pickup_branch': draft.pickupBranch,
      'pickup_method': pickupMethodApi,
      // «أدفع رسوم توصيل المستلم إلى منزله»: sender prepays the
      // recipient home-delivery fee; recipient request then 0.
      'sender_pays_home_delivery': draft.homeDeliveryPrepaidBySender,
      'pickup_city_id': ?pickupCityId,
      'pickup_district_id': ?pickupDistrictId,
      if (isHomePickup && draft.pickupPerson.trim().isNotEmpty)
        'pickup_person': draft.pickupPerson.trim(),
      if (isHomePickup && draft.pickupAddress.trim().isNotEmpty)
        'pickup_address': draft.pickupAddress.trim(),
      if (isHomePickup && draft.pickupAreaName != null)
        'pickup_area_name': draft.pickupAreaName,
      if (isHomePickup && draft.pickupLatitude != null)
        'pickup_latitude': draft.pickupLatitude,
      if (isHomePickup && draft.pickupLongitude != null)
        'pickup_longitude': draft.pickupLongitude,
      // Pickup date is home-pickup only; there is no time slot.
      if (isHomePickup) 'pickup_date': dateStr,
      if (isHomePickup && draft.pickupNote.trim().isNotEmpty)
        'pickup_note': draft.pickupNote.trim(),
      'parcels': [
        for (final p in draft.parcels)
          {
            // Catalog code when the type came from the live
            // parcel-types list (incl. admin-approved custom types);
            // the built-in enum name otherwise — both are accepted
            // by the backend (`type` / `type_code`).
            if (p.typeCode != null)
              'type_code': p.typeCode
            else
              'type': p.type.name,
            'description': p.description.trim(),
            'item_count': p.itemCount,
            // No weight: the customer never enters it; courier/
            // branch records the actual weight at receipt and
            // only then is the price calculated.
            'is_fragile': p.isFragile,
            'has_chemicals': p.hasChemicals,
          },
      ],
    };
    return body;
  }

  Future<RemoteShipment> trackShipment(String trackingNumber) => _readCached(
    StorageKeys.cachedShipmentDetails,
    'track:${trackingNumber.trim()}',
    () => _client.get(ApiEndpoints.trackShipment(trackingNumber.trim())),
    (raw) {
      final map = _asMap(raw);
      final shipmentMap = map['shipment'] is Map
          ? Map<String, dynamic>.from(map['shipment'] as Map)
          : map;
      return RemoteShipment.fromJson(shipmentMap);
    },
  );

  /// Sender edit while `awaiting_pickup` — full payload, same
  /// shape as create (`StoreCustomerShipmentRequest`); the server
  /// reprices and keeps tracking number / pickup code / status.
  Future<RemoteShipment> updateShipment(
    int shipmentId,
    Map<String, dynamic> body,
  ) async {
    final raw = await _client.put(
      ApiEndpoints.customerShipmentById(shipmentId),
      data: body,
    );
    await _invalidateShipments();
    return _shipmentFrom(raw);
  }

  /// Sender delete (soft delete on the server) while `awaiting_pickup` (Ahmed's rule:
  /// the shipment leaves every list; cancel only changes the status).
  Future<void> deleteShipment(int shipmentId) async {
    await _client.delete(ApiEndpoints.customerShipmentById(shipmentId));
    await _invalidateShipments();
  }

  Future<RemoteShipment> cancelShipment(int shipmentId) async {
    final raw = await _client.post(ApiEndpoints.cancelShipment(shipmentId));
    await _invalidateShipments();
    return _shipmentFrom(raw);
  }

  /// Undo a sender cancellation: back to `awaiting_pickup`.
  Future<RemoteShipment> uncancelShipment(int shipmentId) async {
    final raw = await _client.post(ApiEndpoints.uncancelShipment(shipmentId));
    await _invalidateShipments();
    return _shipmentFrom(raw);
  }

  RemoteShipment _shipmentFrom(Object? raw) {
    final map = _asMap(raw);
    final shipmentMap = map['shipment'] is Map
        ? Map<String, dynamic>.from(map['shipment'] as Map)
        : map;
    return RemoteShipment.fromJson(shipmentMap);
  }

  Future<List<CustomerSuggestion>> getMySuggestions() => _readCached(
    StorageKeys.cachedSuggestions,
    'main',
    () => _client.get(ApiEndpoints.customerSuggestions),
    (raw) {
      final map = _asMap(raw);
      final list = map['data'];
      if (list is! List) return const <CustomerSuggestion>[];
      return list
          .whereType<Map>()
          .map((e) => CustomerSuggestion.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    },
  );

  Future<CustomerSuggestion> submitSuggestion({
    required String category,
    required String message,
  }) async {
    final raw = await _client.post(
      ApiEndpoints.customerSuggestions,
      data: {
        'category': category == 'report' ? 'بلاغ' : 'اقتراح',
        'message': message.trim(),
      },
    );
    final map = _asMap(raw);
    await _invalidate(const [StorageKeys.cachedSuggestions]);
    final inner = map['suggestion'] ?? map['data'] ?? map;
    return CustomerSuggestion.fromJson(Map<String, dynamic>.from(inner as Map));
  }

  Future<bool> toggleFavorite(int shipmentId) async {
    final raw = await _client.post(
      ApiEndpoints.toggleFavoriteShipment(shipmentId),
    );
    final map = _asMap(raw);
    await _invalidateShipments();
    return map['is_favorite'] == true;
  }

  Future<ShipmentOutcome> verifyReceipt({
    required int shipmentId,
    required String code,
  }) async {
    final raw = await _client.post(
      ApiEndpoints.verifyShipmentReceipt(shipmentId),
      data: {'code': code.trim()},
    );
    final map = _asMap(raw);
    await _invalidateShipments();
    final shipment = map['shipment'] is Map
        ? RemoteShipment.fromJson(
            Map<String, dynamic>.from(map['shipment'] as Map),
          )
        : null;
    return ShipmentOutcome(
      shipmentId: shipment?.id ?? shipmentId,
      trackingNumber: shipment?.trackingNumber,
      parcelsCount: shipment?.parcelsCount,
      totalWeightKg: shipment?.effectiveTotalWeight,
      finalPriceRial: shipment?.effectiveTotalPrice,
      // Phase 8: verify-receipt returns the SAME pickup code the
      // customer gave the courier (no `BR-` prefix anymore); an
      // absent code stays empty rather than an invented placeholder.
      branchConfirmationCode: map['branch_confirmation_code']?.toString() ?? '',
    );
  }

  /// Notifications are kept on-device per the spec: the last
  /// successful fetch is cached and served when the live call
  /// fails, so the list still opens offline.
  Future<List<AppNotification>> getNotifications({String? query}) async {
    List<AppNotification> fetched;
    try {
      final raw = await _client.get(
        ApiEndpoints.customerNotifications,
        queryParameters: (query != null && query.trim().isNotEmpty)
            ? {'q': query.trim()}
            : null,
      );
      final map = _asMap(raw);
      final list = map['data'];
      if (list is! List) return const [];
      fetched = list.whereType<Map>().map((e) {
        final m = Map<String, dynamic>.from(e);
        return AppNotification(
          id: (m['id'] as num?)?.toInt() ?? 0,
          title: m['title']?.toString() ?? '',
          body: m['body']?.toString() ?? '',
          timeLabel: _formatTime(m['created_at']?.toString()),
          isRead: m['is_read'] == true,
          createdAt: DateTime.tryParse(m['created_at']?.toString() ?? ''),
          shipmentTrackingNumber: m['shipment_tracking_number']?.toString(),
        );
      }).toList();
      final cache = _cache;
      if (cache != null && (query == null || query.trim().isEmpty)) {
        try {
          await cache.setJson(StorageKeys.cachedNotifications, {
            'items': fetched
                .map(
                  (n) => {
                    'id': n.id,
                    'title': n.title,
                    'body': n.body,
                    'timeLabel': n.timeLabel,
                    'is_read': n.isRead,
                    'created_at': n.createdAt?.toIso8601String(),
                    'shipment_tracking_number': n.shipmentTrackingNumber,
                  },
                )
                .toList(),
          });
        } catch (_) {
          // Cache write failure must not fail the live list.
        }
      }
      OfflineState.clearStale();
      return fetched;
    } catch (error) {
      if (!_isOffline(error)) rethrow;
      final cached = await getCachedNotifications();
      if (cached.isNotEmpty) {
        OfflineState.markStale();
        return cached;
      }
      rethrow;
    }
  }

  Future<List<AppNotification>> getCachedNotifications() async {
    final cache = _cache;
    if (cache == null) return const [];
    final stored = cache.getJson(StorageKeys.cachedNotifications);
    final items = stored?['items'];
    if (items is! List) return const [];
    return items.whereType<Map>().map((e) {
      final m = Map<String, dynamic>.from(e);
      return AppNotification(
        id: (m['id'] as num?)?.toInt() ?? 0,
        title: m['title']?.toString() ?? '',
        body: m['body']?.toString() ?? '',
        timeLabel: m['timeLabel']?.toString() ?? '',
        isRead: m['is_read'] == true,
        createdAt: DateTime.tryParse(m['created_at']?.toString() ?? ''),
        shipmentTrackingNumber: m['shipment_tracking_number']?.toString(),
      );
    }).toList();
  }

  Future<void> markNotificationRead(int id) async {
    await _client.patch(ApiEndpoints.markNotificationRead(id));
    await _invalidate(const [StorageKeys.cachedNotifications]);
  }

  Future<void> markAllNotificationsRead() async {
    await _client.post(ApiEndpoints.markAllNotificationsRead);
    await _invalidate(const [StorageKeys.cachedNotifications]);
  }

  /// The customer's ONE saved address, or null when none is saved
  /// yet. The backend keeps a single address per customer; if a
  /// legacy list ever comes back, the default (else first) wins.
  Future<SavedAddress?> getAddress() => _readCached(
    StorageKeys.cachedAddress,
    'main',
    () => _client.get(ApiEndpoints.customerAddresses),
    _parseAddress,
  );

  SavedAddress? _parseAddress(Object? raw) {
    final map = _asMap(raw);
    final data = map['data'] ?? map['address'];
    if (data is Map) {
      return SavedAddress.fromJson(Map<String, dynamic>.from(data));
    }
    if (data is! List) return null;
    final list = data
        .whereType<Map>()
        .map((e) => SavedAddress.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    if (list.isEmpty) return null;
    return list.where((a) => a.isDefault).firstOrNull ?? list.first;
  }

  /// Saves the customer's ONE address. The backend upserts: the
  /// first save creates it, every later save edits that same
  /// address — there is never a second one.
  Future<SavedAddress> saveAddress({
    required String label,
    required int cityId,
    int? districtId,
    required String addressLine,
    double? latitude,
    double? longitude,
  }) async {
    final data = {
      'label': label.trim(),
      'city_id': cityId,
      'district_id': ?districtId,
      'address_line': addressLine.trim(),
      // The map point travels with the address so saved-address
      // pickup gives the courier a pin, like «عنوان آخر» does.
      'latitude': ?latitude,
      'longitude': ?longitude,
      'is_default': true,
    };
    final raw = await _client.post(
      ApiEndpoints.customerAddresses,
      data: data,
      idempotencyKey: _idempotency.keyFor('save-address', data),
    );
    _idempotency.complete('save-address');
    // The profile carries the same address (city/district/
    // current_address), so its offline copy must go too — a
    // stale cached profile would resurrect the old address.
    await _invalidate(const [
      StorageKeys.cachedAddress,
      StorageKeys.cachedProfile,
    ]);
    final map = _asMap(raw);
    final addr = map['address'] is Map
        ? Map<String, dynamic>.from(map['address'] as Map)
        : map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : map;
    return SavedAddress.fromJson(addr);
  }

  // --- Account-edit requests (never a direct personal change) ---

  /// `GET /customer/account-edit-requests/mine` — the latest
  /// request and its status/rejection reason, or null when the
  /// customer never submitted one.
  Future<AccountEditRequest?> getMyAccountEditRequest() => _readCached(
    StorageKeys.cachedAccountEditRequest,
    'main',
    () => _client.get(ApiEndpoints.myAccountEditRequest),
    _parseAccountEditRequest,
  );

  /// `POST /customer/account-edit-requests` with exactly the
  /// requested personal fields. The profile itself does not
  /// change until the admin approves.
  Future<AccountEditRequest?> submitAccountEditRequest({
    required String name,
    required String phone,
    required String gender,
    required String identityType,
    required String identityNumber,
    required String identityExpiryDate,
    required int? cityId,
    required int? districtId,
  }) async {
    final data = <String, dynamic>{
      'name': name.trim(),
      'phone': AppValidators.normalizeYemeniPhone(phone) ?? phone.trim(),
      'gender': gender,
      'identity_type': identityType,
      'identity_number': identityNumber.trim(),
      'identity_expiry_date': identityExpiryDate.trim(),
      'city_id': ?cityId,
      'district_id': ?districtId,
    };
    final raw = await _client.post(
      ApiEndpoints.accountEditRequests,
      data: data,
      idempotencyKey: _idempotency.keyFor('account-edit-request', data),
    );
    _idempotency.complete('account-edit-request');
    await _invalidate(const [StorageKeys.cachedAccountEditRequest]);
    return _parseAccountEditRequest(raw);
  }

  AccountEditRequest? _parseAccountEditRequest(Object? raw) {
    final map = _asMap(raw);
    for (final key in ['request', 'data', 'account_edit_request']) {
      final value = map[key];
      if (value is Map) {
        return AccountEditRequest.fromJson(Map<String, dynamic>.from(value));
      }
      if (value is List && value.isNotEmpty && value.first is Map) {
        return AccountEditRequest.fromJson(
          Map<String, dynamic>.from(value.first as Map),
        );
      }
    }
    if (map['status'] != null) return AccountEditRequest.fromJson(map);
    return null;
  }

  Map<String, dynamic> _asMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'الآن';
    // «قبل …» — genitive: قبل دقيقة واحدة / قبل دقيقتين /
    // قبل 5 دقائق / قبل 11 دقيقةً, never «قبل 1 دقيقة».
    if (diff.inMinutes < 60) {
      return 'قبل ${ArabicCount.minutes(diff.inMinutes, grammaticalCase: ArabicCountCase.genitive)}';
    }
    if (diff.inHours < 24) {
      return 'قبل ${ArabicCount.hours(diff.inHours, grammaticalCase: ArabicCountCase.genitive)}';
    }
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
