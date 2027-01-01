/// Reference data served by `GET /customer/reference/*` and
/// `GET /branches/{id}/available-dates` (Phase 8). Every list is
/// parsed from the live payload — no hard-coded cities, branches,
/// prices or parcel types anywhere in the app.
library;

import '../utils/formatters.dart';

class ReferenceDistrict {
  const ReferenceDistrict({
    required this.id,
    required this.cityId,
    required this.nameAr,
    this.nameEn,
    this.code,
    this.deliveryPrice,
  });

  final int id;
  final int cityId;
  final String nameAr;
  final String? nameEn;

  /// Stable machine-readable identifier (`al_hawk`): the key for
  /// `if` checks — names change and IDs differ per environment.
  final String? code;

  /// Intra-city delivery fee for this district (ريال), when the
  /// admin set one; null = fall back to the city's fee.
  final double? deliveryPrice;

  String get displayName => nameAr;

  factory ReferenceDistrict.fromJson(Map<String, dynamic> json) =>
      ReferenceDistrict(
        id: (json['id'] as num?)?.toInt() ?? 0,
        cityId: (json['city_id'] as num?)?.toInt() ?? 0,
        nameAr: json['name_ar']?.toString() ?? '',
        nameEn: json['name_en']?.toString(),
        code: json['code']?.toString(),
        // Decimal column may arrive as a string; zero = not set.
        deliveryPrice: Formatters.positiveDecimal(json['delivery_price']),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'city_id': cityId,
    'name_ar': nameAr,
    if (nameEn != null) 'name_en': nameEn,
    if (code != null) 'code': code,
    if (deliveryPrice != null) 'delivery_price': deliveryPrice,
  };
}

class ReferenceCity {
  const ReferenceCity({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.code,
    this.deliveryPrice,
    this.districts = const [],
  });

  final int id;
  final String nameAr;
  final String? nameEn;

  /// Stable machine-readable identifier (`al_hudaydah`): the key
  /// for `if` checks — names change and IDs differ per environment.
  final String? code;

  /// Intra-city delivery fee for the whole city (ريال), when the
  /// admin set one; a district fee overrides it.
  final double? deliveryPrice;

  final List<ReferenceDistrict> districts;

  String get displayName => nameAr;

  factory ReferenceCity.fromJson(Map<String, dynamic> json) {
    final rawDistricts = json['districts'];
    final districts = rawDistricts is List
        ? rawDistricts
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              // Districts are soft-deleted on the server: a deleted
              // district never reappears in a picker.
              .where((e) => e['deleted_at'] == null)
              .map(ReferenceDistrict.fromJson)
              .toList()
        : const <ReferenceDistrict>[];
    return ReferenceCity(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameAr: json['name_ar']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['name_en']?.toString(),
      code: json['code']?.toString(),
      deliveryPrice: Formatters.positiveDecimal(json['delivery_price']),
      districts: districts,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name_ar': nameAr,
    if (nameEn != null) 'name_en': nameEn,
    if (code != null) 'code': code,
    if (deliveryPrice != null) 'delivery_price': deliveryPrice,
    'districts': districts.map((d) => d.toJson()).toList(),
  };
}

/// «رسوم التوصيل إلى المنزل» for a chosen address (Ahmed,
/// 2026-12-28): the district's delivery price when one exists,
/// else the city's, else null — the fee is PAID by the recipient,
/// never free, and never invented as 0 when no price is set. The
/// server charges exactly this on request (`home_delivery_fee`).
double? homeDeliveryFeeFor(
  List<ReferenceCity> cities, {
  int? cityId,
  int? districtId,
}) {
  ReferenceCity? city;
  for (final c in cities) {
    if (cityId != null && c.id == cityId) city = c;
    for (final d in c.districts) {
      if (districtId != null && d.id == districtId) {
        if (d.deliveryPrice != null) return d.deliveryPrice;
        city ??= c;
      }
    }
  }
  return city?.deliveryPrice;
}

class ReferenceBranch {
  const ReferenceBranch({
    required this.id,
    required this.name,
    this.cityId,
    this.districtId,
    this.cityName,
    this.districtName,
    this.deliveryPrice,
    this.addressDetails,
    this.phone,
  });

  final int id;
  final String name;

  /// Catalog ids from the live payload (`city_id` / `district_id`,
  /// also nested under `city` / `district`). The district id is
  /// what the same-district delivery-branch rule compares against
  /// the pickup district — names alone cannot decide it (the same
  /// district name can exist in more than one city). Null when the
  /// backend has not assigned the branch a district yet.
  final int? cityId;
  final int? districtId;
  final String? cityName;
  final String? districtName;
  final double? deliveryPrice;

  /// Street address from `address_details` when the branch has
  /// one recorded; null hides the address row (never invented).
  final String? addressDetails;

  /// Branch phone when the payload carries one (`phone` /
  /// `contact_phone`); the branches table has no phone column
  /// yet, so this is null today and the row stays hidden.
  final String? phone;

  /// True only when both districts are known and equal: an
  /// unknown branch district never blocks a choice on the client
  /// (the server validation remains the last word).
  bool isInDistrict(int? districtId) =>
      districtId != null &&
      this.districtId != null &&
      this.districtId == districtId;

  factory ReferenceBranch.fromJson(Map<String, dynamic> json) {
    final city = json['city'];
    final district = json['district'];
    int? idOf(Object? flat, Object? nested) =>
        (flat as num?)?.toInt() ??
        (nested is Map ? (nested['id'] as num?)?.toInt() : null);
    return ReferenceBranch(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      cityId: idOf(json['city_id'], city),
      districtId: idOf(json['district_id'], district),
      cityName: city is Map
          ? (city['name_ar']?.toString() ?? city['name']?.toString())
          : json['city_name']?.toString(),
      districtName: district is Map
          ? (district['name_ar']?.toString() ?? district['name']?.toString())
          : json['district_name']?.toString(),
      // Decimal column may arrive as a string; zero = no fee set.
      deliveryPrice: Formatters.positiveDecimal(json['delivery_price']),
      addressDetails: _textOrNull(json['address_details'] ?? json['address']),
      phone: _textOrNull(json['phone'] ?? json['contact_phone']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (cityId != null) 'city_id': cityId,
    if (districtId != null) 'district_id': districtId,
    if (cityName != null) 'city_name': cityName,
    if (districtName != null) 'district_name': districtName,
    if (deliveryPrice != null) 'delivery_price': deliveryPrice,
    if (addressDetails != null) 'address_details': addressDetails,
    if (phone != null) 'phone': phone,
  };

  static String? _textOrNull(Object? value) {
    final text = value?.toString().trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}

/// One row of `GET /customer/reference/prices` — the price of one
/// kilogram on a route plus the route's flat price, both from the
/// `shipping_prices` table. Nothing here is hard-coded.
class ShippingPriceRow {
  const ShippingPriceRow({
    required this.sourceCityId,
    required this.destinationCityId,
    this.sourceCityName,
    this.destinationCityName,
    this.price,
    this.pricePerKg,
  });

  final int sourceCityId;
  final int destinationCityId;
  final String? sourceCityName;
  final String? destinationCityName;

  /// Flat route price (ريال), when the backend sets one.
  final double? price;

  /// Price per kilogram (ريال/كجم), when the backend sets one.
  final double? pricePerKg;

  String get routeLabel {
    final from = sourceCityName ?? '$sourceCityId';
    final to = destinationCityName ?? '$destinationCityId';
    return '$from ← $to';
  }

  factory ShippingPriceRow.fromJson(Map<String, dynamic> json) {
    final source = json['source_city'];
    final destination = json['destination_city'];
    String? cityName(Object? rel, String? flat) {
      if (rel is Map) {
        return rel['name_ar']?.toString() ?? rel['name']?.toString();
      }
      return flat;
    }

    return ShippingPriceRow(
      sourceCityId: (json['source_city_id'] as num?)?.toInt() ?? 0,
      destinationCityId: (json['destination_city_id'] as num?)?.toInt() ?? 0,
      sourceCityName: cityName(source, json['source_city_name']?.toString()),
      destinationCityName: cityName(
        destination,
        json['destination_city_name']?.toString(),
      ),
      // Decimal columns may arrive as strings; zero = not priced.
      price: Formatters.positiveDecimal(json['price']),
      pricePerKg: Formatters.positiveDecimal(json['price_per_kg']),
    );
  }

  Map<String, dynamic> toJson() => {
    'source_city_id': sourceCityId,
    'destination_city_id': destinationCityId,
    if (sourceCityName != null) 'source_city_name': sourceCityName,
    if (destinationCityName != null)
      'destination_city_name': destinationCityName,
    if (price != null) 'price': price,
    if (pricePerKg != null) 'price_per_kg': pricePerKg,
  };
}

/// One row of `GET /customer/reference/parcel-types` — the catalog
/// code is what the shipment endpoint accepts as `type_code`.
class ParcelTypeRef {
  const ParcelTypeRef({required this.code, required this.nameAr, this.nameEn});

  final String code;
  final String nameAr;
  final String? nameEn;

  factory ParcelTypeRef.fromJson(Map<String, dynamic> json) => ParcelTypeRef(
    code: json['code']?.toString() ?? '',
    nameAr: json['name_ar']?.toString() ?? json['name']?.toString() ?? '',
    nameEn: json['name_en']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'code': code,
    'name_ar': nameAr,
    if (nameEn != null) 'name_en': nameEn,
  };
}

/// A registered customer found by
/// `GET /customer/recipients/search?phone=` — the sender confirms
/// the match on their side; nothing here auto-fills a shipment.
class RecipientResult {
  const RecipientResult({
    required this.name,
    required this.phone,
    this.city,
    this.district,
  });

  final String name;
  final String phone;
  final String? city;
  final String? district;

  factory RecipientResult.fromJson(Map<String, dynamic> json) =>
      RecipientResult(
        name: json['name']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        city: json['city']?.toString(),
        district: json['district']?.toString(),
      );
}

/// One open pickup day from `GET /branches/{id}/available-dates` —
/// holidays and closed working days are already excluded by the
/// server; the client only renders what it returns.
class AvailableDate {
  const AvailableDate({
    required this.date,
    required this.weekday,
    this.openTime,
    this.closeTime,
  });

  /// `yyyy-MM-dd`.
  final String date;
  final int weekday;
  final String? openTime;
  final String? closeTime;

  DateTime get asDateTime => DateTime.parse(date);

  factory AvailableDate.fromJson(Map<String, dynamic> json) => AvailableDate(
    date: json['date']?.toString() ?? '',
    weekday: (json['weekday'] as num?)?.toInt() ?? 0,
    openTime: json['open_time']?.toString(),
    closeTime: json['close_time']?.toString(),
  );
}

/// The customer's own profile (`GET /customer/profile`): the
/// registered address the home-delivery screen confirms. The
/// profile carries `city_id`/`district_id` only — no stored
/// city/district name strings.
class CustomerProfile {
  const CustomerProfile({
    this.cityId,
    this.districtId,
    this.cityCode,
    this.districtCode,
    this.currentAddress,
  });

  final int? cityId;
  final int? districtId;

  /// Stable codes (`city_code` / `district_code` from the profile):
  /// the keys for `if` checks — IDs are authoritative for
  /// resolving the registered address.
  final String? cityCode;
  final String? districtCode;

  final String? currentAddress;

  bool get hasRegisteredAddress =>
      currentAddress != null && currentAddress!.trim().isNotEmpty;

  String get addressLabel => currentAddress ?? '';

  factory CustomerProfile.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    final map = customer is Map ? Map<String, dynamic>.from(customer) : json;
    return CustomerProfile(
      cityId: (map['city_id'] as num?)?.toInt(),
      districtId: (map['district_id'] as num?)?.toInt(),
      cityCode: map['city_code']?.toString(),
      districtCode: map['district_code']?.toString(),
      currentAddress: map['current_address']?.toString(),
    );
  }
}
