import '../../features/notifications/domain/entities/app_notification.dart';
import '../../features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import '../../features/shipment_lifecycle/domain/entities/shipment_outcome.dart';
import '../constants/api_endpoints.dart';
import '../network/api_client.dart';
import '../utils/app_validators.dart';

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
        status: json['status']?.toString() ?? 'pending',
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString(),
        occurredAt: json['occurred_at']?.toString() ?? '',
      );
}

class RemoteShipment {
  const RemoteShipment({
    required this.id,
    required this.trackingNumber,
    required this.status,
    required this.recipientName,
    required this.recipientPhone,
    this.senderBranchName,
    this.receiverBranchName,
    this.pickupBranchName,
    this.pickupPerson,
    this.pickupAddress,
    this.totalWeight = 0,
    this.totalPrice = 0,
    this.parcelsCount = 1,
    this.isFavorite = false,
    this.expectedDeliveryAt,
    this.trackingEvents = const [],
  });

  final int id;
  final String trackingNumber;
  final String status;
  final String recipientName;
  final String recipientPhone;
  final String? senderBranchName;
  final String? receiverBranchName;
  final String? pickupBranchName;
  final String? pickupPerson;
  final String? pickupAddress;
  final double totalWeight;
  final double totalPrice;
  final int parcelsCount;
  final bool isFavorite;
  final String? expectedDeliveryAt;
  final List<RemoteTrackingEvent> trackingEvents;

  String get routeLabel {
    final from = senderBranchName ?? pickupAddress ?? 'صنعاء';
    final to = receiverBranchName ?? pickupBranchName ?? 'تعز';
    return '$from ← $to';
  }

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

    return RemoteShipment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      trackingNumber: json['tracking_number']?.toString() ?? '#${json['id']}',
      status: json['status']?.toString() ?? 'pending',
      recipientName: json['recipient_name']?.toString() ?? '',
      recipientPhone: json['recipient_phone']?.toString() ?? '',
      senderBranchName: sender is Map ? sender['name']?.toString() : null,
      receiverBranchName: receiver is Map ? receiver['name']?.toString() : null,
      pickupBranchName: json['pickup_branch_name']?.toString(),
      pickupPerson: json['pickup_person']?.toString(),
      pickupAddress: json['pickup_address']?.toString(),
      totalWeight: (json['total_weight'] as num?)?.toDouble() ?? 0,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0,
      parcelsCount: (json['parcels_count'] as num?)?.toInt() ?? 1,
      isFavorite: json['is_favorite'] == true,
      expectedDeliveryAt: json['expected_delivery_at']?.toString(),
      trackingEvents: events,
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
              .map((e) => RemoteShipment.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : const <RemoteShipment>[];
    return CustomerDashboardData(
      inTransit: (stats['in_transit'] as num?)?.toInt() ?? 0,
      atBranch: (stats['at_branch'] as num?)?.toInt() ?? 0,
      delivered: (stats['delivered'] as num?)?.toInt() ?? 0,
      pending: (stats['pending'] as num?)?.toInt() ?? 0,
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

class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.city,
    this.district,
    required this.addressLine,
    this.isDefault = false,
  });

  final int id;
  final String label;
  final String city;
  final String? district;
  final String addressLine;
  final bool isDefault;

  factory SavedAddress.fromJson(Map<String, dynamic> json) => SavedAddress(
    id: (json['id'] as num?)?.toInt() ?? 0,
    label: json['label']?.toString() ?? 'المنزل',
    city: json['city']?.toString() ?? '',
    district: json['district']?.toString(),
    addressLine: json['address_line']?.toString() ?? '',
    isDefault: json['is_default'] == true,
  );
}

/// Unified customer API service wired to `ydan-biad-backend`.
class CustomerApiService {
  const CustomerApiService(this._client);

  final ApiClient _client;

  Future<CustomerDashboardData> getDashboard() async {
    final raw = await _client.get(ApiEndpoints.customerDashboard);
    return CustomerDashboardData.fromJson(_asMap(raw));
  }

  Future<CustomerShipmentsPage> getShipments({
    String? status,
    String? query,
    bool favoritesOnly = false,
  }) async {
    final params = <String, dynamic>{};
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();
    if (favoritesOnly) params['favorites_only'] = true;

    final raw = await _client.get(
      ApiEndpoints.customerShipments,
      queryParameters: params.isEmpty ? null : params,
    );
    final map = _asMap(raw);
    final rawList = map['data'];
    final shipments = rawList is List
        ? rawList
              .whereType<Map>()
              .map((e) => RemoteShipment.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : const <RemoteShipment>[];
    final rawCounts = map['counts'];
    final counts = <String, int>{};
    if (rawCounts is Map) {
      for (final entry in rawCounts.entries) {
        counts[entry.key.toString()] = (entry.value as num?)?.toInt() ?? 0;
      }
    }
    return CustomerShipmentsPage(shipments: shipments, counts: counts);
  }

  Future<RemoteShipment> createShipment(ShipmentDraft draft) async {
    final pickupMethodApi = switch (draft.pickupMethod) {
      PickupMethod.savedAddress => 'current_address',
      PickupMethod.anotherAddress => 'another_address',
      PickupMethod.dropOffAtBranch => 'branch_dropoff',
    };
    final date = draft.pickupDate ?? DateTime.now().add(const Duration(days: 1));
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final body = <String, dynamic>{
      'recipient_name': draft.recipientName.trim(),
      'recipient_phone':
          AppValidators.normalizeYemeniPhone(draft.recipientPhone) ??
          draft.recipientPhone.trim(),
      if (draft.recipientAltPhone.trim().isNotEmpty)
        'recipient_alt_phone':
            AppValidators.normalizeYemeniPhone(draft.recipientAltPhone) ??
            draft.recipientAltPhone.trim(),
      'pickup_branch': draft.pickupBranch,
      'pickup_method': pickupMethodApi,
      if (draft.pickupPerson.trim().isNotEmpty)
        'pickup_person': draft.pickupPerson.trim(),
      if (draft.pickupAddress.trim().isNotEmpty)
        'pickup_address': draft.pickupAddress.trim(),
      if (draft.pickupAreaName != null)
        'pickup_area_name': draft.pickupAreaName,
      if (draft.pickupLatitude != null)
        'pickup_latitude': draft.pickupLatitude,
      if (draft.pickupLongitude != null)
        'pickup_longitude': draft.pickupLongitude,
      'pickup_date': dateStr,
      'pickup_slot': draft.pickupSlot.name,
      if (draft.pickupNote.trim().isNotEmpty)
        'pickup_note': draft.pickupNote.trim(),
      'parcels': [
        for (final p in draft.parcels)
          {
            'type': p.type.name,
            'description': p.description.trim(),
            'item_count': p.itemCount,
            'weight': 1.0,
            'is_fragile': p.isFragile,
            'has_chemicals': p.hasChemicals,
          },
      ],
    };

    final raw = await _client.post(ApiEndpoints.customerShipments, data: body);
    final map = _asMap(raw);
    final shipmentMap = map['shipment'] is Map
        ? Map<String, dynamic>.from(map['shipment'] as Map)
        : map;
    return RemoteShipment.fromJson(shipmentMap);
  }

  Future<RemoteShipment> trackShipment(String trackingNumber) async {
    final raw = await _client.get(
      ApiEndpoints.trackShipment(trackingNumber.trim()),
    );
    final map = _asMap(raw);
    final shipmentMap = map['shipment'] is Map
        ? Map<String, dynamic>.from(map['shipment'] as Map)
        : map;
    return RemoteShipment.fromJson(shipmentMap);
  }

  Future<bool> toggleFavorite(int shipmentId) async {
    final raw = await _client.post(
      ApiEndpoints.toggleFavoriteShipment(shipmentId),
    );
    final map = _asMap(raw);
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
    final shipment = map['shipment'] is Map
        ? RemoteShipment.fromJson(
            Map<String, dynamic>.from(map['shipment'] as Map),
          )
        : null;
    return ShipmentOutcome(
      shipmentId: shipment?.id ?? shipmentId,
      parcelsCount: shipment?.parcelsCount ?? 1,
      totalWeightKg: shipment?.totalWeight ?? 0,
      finalPriceRial: shipment?.totalPrice.round() ?? 0,
      branchConfirmationCode:
          map['branch_confirmation_code']?.toString() ?? 'BR-000000',
    );
  }

  Future<List<AppNotification>> getNotifications({String? query}) async {
    final raw = await _client.get(
      ApiEndpoints.customerNotifications,
      queryParameters: (query != null && query.trim().isNotEmpty)
          ? {'q': query.trim()}
          : null,
    );
    final map = _asMap(raw);
    final list = map['data'];
    if (list is! List) return const [];
    return list.whereType<Map>().map((e) {
      final m = Map<String, dynamic>.from(e);
      return AppNotification(
        id: (m['id'] as num?)?.toInt() ?? 0,
        title: m['title']?.toString() ?? '',
        body: m['body']?.toString() ?? '',
        timeLabel: _formatTime(m['created_at']?.toString()),
        isRead: m['is_read'] == true,
      );
    }).toList();
  }

  Future<void> markNotificationRead(int id) async {
    await _client.patch(ApiEndpoints.markNotificationRead(id));
  }

  Future<List<SavedAddress>> getAddresses() async {
    final raw = await _client.get(ApiEndpoints.customerAddresses);
    final map = _asMap(raw);
    final list = map['data'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => SavedAddress.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SavedAddress> createAddress({
    required String label,
    required String city,
    String? district,
    required String addressLine,
    bool isDefault = false,
  }) async {
    final raw = await _client.post(
      ApiEndpoints.customerAddresses,
      data: {
        'label': label.trim(),
        'city': city.trim(),
        if (district != null && district.trim().isNotEmpty)
          'district': district.trim(),
        'address_line': addressLine.trim(),
        'is_default': isDefault,
      },
    );
    final map = _asMap(raw);
    final addr = map['address'] is Map
        ? Map<String, dynamic>.from(map['address'] as Map)
        : map;
    return SavedAddress.fromJson(addr);
  }

  Future<void> deleteAddress(int id) async {
    await _client.delete(ApiEndpoints.customerAddressById(id));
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
    if (diff.inMinutes < 60) return 'قبل ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'قبل ${diff.inHours} ساعة';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
