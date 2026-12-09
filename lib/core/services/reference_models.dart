/// Reference data served by `GET /customer/reference/*` and
/// `GET /branches/{id}/available-dates` (Phase 8). Every list is
/// parsed from the live payload — no hard-coded cities, branches,
/// prices or parcel types anywhere in the app.
library;

class ReferenceDistrict {
  const ReferenceDistrict({
    required this.id,
    required this.cityId,
    required this.nameAr,
    this.nameEn,
  });

  final int id;
  final int cityId;
  final String nameAr;
  final String? nameEn;

  String get displayName => nameAr;

  factory ReferenceDistrict.fromJson(Map<String, dynamic> json) =>
      ReferenceDistrict(
        id: (json['id'] as num?)?.toInt() ?? 0,
        cityId: (json['city_id'] as num?)?.toInt() ?? 0,
        nameAr: json['name_ar']?.toString() ?? '',
        nameEn: json['name_en']?.toString(),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'city_id': cityId,
    'name_ar': nameAr,
    if (nameEn != null) 'name_en': nameEn,
  };
}

class ReferenceCity {
  const ReferenceCity({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.districts = const [],
  });

  final int id;
  final String nameAr;
  final String? nameEn;
  final List<ReferenceDistrict> districts;

  String get displayName => nameAr;

  factory ReferenceCity.fromJson(Map<String, dynamic> json) {
    final rawDistricts = json['districts'];
    final districts = rawDistricts is List
        ? rawDistricts
              .whereType<Map>()
              .map(
                (e) => ReferenceDistrict.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : const <ReferenceDistrict>[];
    return ReferenceCity(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameAr: json['name_ar']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['name_en']?.toString(),
      districts: districts,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name_ar': nameAr,
    if (nameEn != null) 'name_en': nameEn,
    'districts': districts.map((d) => d.toJson()).toList(),
  };
}

class ReferenceBranch {
  const ReferenceBranch({
    required this.id,
    required this.name,
    this.cityName,
    this.districtName,
    this.deliveryPrice,
  });

  final int id;
  final String name;
  final String? cityName;
  final String? districtName;
  final double? deliveryPrice;

  factory ReferenceBranch.fromJson(Map<String, dynamic> json) {
    final city = json['city'];
    final district = json['district'];
    return ReferenceBranch(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      cityName: city is Map
          ? (city['name_ar']?.toString() ?? city['name']?.toString())
          : json['city_name']?.toString(),
      districtName: district is Map
          ? (district['name_ar']?.toString() ?? district['name']?.toString())
          : json['district_name']?.toString(),
      deliveryPrice: (json['delivery_price'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (cityName != null) 'city_name': cityName,
    if (districtName != null) 'district_name': districtName,
    if (deliveryPrice != null) 'delivery_price': deliveryPrice,
  };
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
      price: (json['price'] as num?)?.toDouble(),
      pricePerKg: (json['price_per_kg'] as num?)?.toDouble(),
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
  const ParcelTypeRef({
    required this.code,
    required this.nameAr,
    this.nameEn,
  });

  final String code;
  final String nameAr;
  final String? nameEn;

  factory ParcelTypeRef.fromJson(Map<String, dynamic> json) => ParcelTypeRef(
    code: json['code']?.toString() ?? '',
    nameAr:
        json['name_ar']?.toString() ?? json['name']?.toString() ?? '',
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

  factory AvailableDate.fromJson(Map<String, dynamic> json) =>
      AvailableDate(
        date: json['date']?.toString() ?? '',
        weekday: (json['weekday'] as num?)?.toInt() ?? 0,
        openTime: json['open_time']?.toString(),
        closeTime: json['close_time']?.toString(),
      );
}

/// The customer's own profile (`GET /customer/profile`): the
/// registered address the home-delivery screen confirms.
class CustomerProfile {
  const CustomerProfile({
    this.city,
    this.district,
    this.cityId,
    this.districtId,
    this.currentAddress,
  });

  final String? city;
  final String? district;
  final int? cityId;
  final int? districtId;
  final String? currentAddress;

  bool get hasRegisteredAddress =>
      currentAddress != null && currentAddress!.trim().isNotEmpty;

  String get addressLabel {
    final parts = [
      if (city != null && city!.isNotEmpty) city,
      if (district != null && district!.isNotEmpty) district,
      if (currentAddress != null) currentAddress,
    ];
    return parts.join(' — ');
  }

  factory CustomerProfile.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    final map = customer is Map
        ? Map<String, dynamic>.from(customer)
        : json;
    return CustomerProfile(
      city: map['city']?.toString(),
      district: map['district']?.toString(),
      cityId: (map['city_id'] as num?)?.toInt(),
      districtId: (map['district_id'] as num?)?.toInt(),
      currentAddress: map['current_address']?.toString(),
    );
  }
}
