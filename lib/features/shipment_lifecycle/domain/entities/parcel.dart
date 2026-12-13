import 'package:equatable/equatable.dart';

/// أنواع الطرود. The first three are the wizard's main tiles; the
/// rest live behind the «أخرى» tile, which opens the full list —
/// exactly the flow the designs intend for when types are many.
enum ParcelType {
  documents('مستندات'),
  parcel('طرد عام'),
  electronics('إلكترونيات'),
  clothes('ملابس'),
  food('أغذية'),
  medicine('أدوية'),
  books('كتب'),
  cosmetics('عناية وتجميل'),
  toys('ألعاب'),
  furniture('أثاث'),
  other('أخرى');

  const ParcelType(this.label);
  final String label;

  /// The types always visible as tiles in a parcel card.
  static const mainTypes = [documents, parcel, electronics];

  /// The same three as stable catalog codes — the tile strip is
  /// code-based so a catalog type with no enum value (e.g. an
  /// admin-approved custom type) can be a tile too.
  static const mainTypeCodes = ['documents', 'parcel', 'electronics'];

  /// The tile set after [chosenCode] was picked from the «أخرى»
  /// list: the new type REPLACES the first tile — the row always
  /// stays exactly three tiles plus «أخرى», so tiles never shrink
  /// to squeeze in more. A type already tiled (or «أخرى» itself)
  /// changes nothing.
  static List<String> applyChoiceToTiles(
    List<String> tiles,
    String chosenCode,
  ) {
    if (chosenCode == ParcelType.other.name || tiles.contains(chosenCode)) {
      return List.of(tiles);
    }
    if (tiles.isEmpty) return [chosenCode];
    return [chosenCode, ...tiles.skip(1)];
  }

  /// The tiles a NEW parcel starts with: the remembered tile set
  /// itself — the same three tiles the user's last parcel shows,
  /// including the last type they ever chose, however long ago
  /// that was. Falls back to [mainTypeCodes] when nothing is
  /// remembered; an older longer strip is trimmed to its last 3.
  static List<String> tilesForNewParcel(List<String> strip) {
    if (strip.isEmpty) return List.of(mainTypeCodes);
    return strip.length <= 3 ? List.of(strip) : strip.sublist(strip.length - 3);
  }
}

/// طرد واحد داخل الشحنة. A shipment holds a list of these; the «+»
/// next to «تفاصيل الشحنة» appends another one.
class Parcel extends Equatable {
  const Parcel({
    required this.id,
    this.type = ParcelType.documents,
    this.description = '',
    this.itemCount = 1,
    this.isFragile = true,
    this.hasChemicals = false,
    this.tileTypes = ParcelType.mainTypeCodes,
    this.typeCode,
    this.typeNameAr,
  });

  /// Stable identity for widget keys — never reused within a draft.
  final int id;
  final ParcelType type;

  /// A catalog type from the live parcel-types list whose code has
  /// no built-in enum value (e.g. an admin-approved custom type):
  /// sent as `type_code` and shown with [typeNameAr].
  final String? typeCode;
  final String? typeNameAr;

  /// The effective label for the chosen type.
  String get typeLabel => typeNameAr ?? type.label;

  /// The type tiles shown in this parcel's card, before the
  /// trailing «أخرى» tile. Always exactly three codes: a type
  /// picked from the «أخرى» list replaces the first tile (see
  /// [ParcelType.applyChoiceToTiles]); a new parcel starts from
  /// the remembered set. Codes — not enum values — so a catalog
  /// type with no built-in value is a tile like any other, and
  /// the strip survives new types approved later.
  final List<String> tileTypes;
  final String description;
  final int itemCount;
  final bool isFragile;
  final bool hasChemicals;

  Parcel copyWith({
    ParcelType? type,
    String? description,
    int? itemCount,
    bool? isFragile,
    bool? hasChemicals,
    List<String>? tileTypes,
    String? typeCode,
    String? typeNameAr,
  }) {
    return Parcel(
      id: id,
      type: type ?? this.type,
      description: description ?? this.description,
      itemCount: itemCount ?? this.itemCount,
      isFragile: isFragile ?? this.isFragile,
      hasChemicals: hasChemicals ?? this.hasChemicals,
      tileTypes: tileTypes ?? this.tileTypes,
      typeCode: typeCode ?? this.typeCode,
      typeNameAr: typeNameAr ?? this.typeNameAr,
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    description,
    itemCount,
    isFragile,
    hasChemicals,
    tileTypes,
    typeCode,
    typeNameAr,
  ];
}
