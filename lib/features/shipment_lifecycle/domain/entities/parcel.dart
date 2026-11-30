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

  /// The remembered type strip after [chosen] was picked: the
  /// chosen type moves to the end (most recent), the rest keep
  /// their order. «أخرى» itself never enters the strip — it is
  /// the button that opens the full list, not a choice.
  static List<ParcelType> advanceStrip(
    List<ParcelType> strip,
    ParcelType chosen,
  ) {
    if (chosen == ParcelType.other) return List.of(strip);
    return [
      for (final t in strip)
        if (t != chosen) t,
      chosen,
    ];
  }

  /// The tiles a NEW parcel starts with: the last three types of
  /// the remembered strip — the two most recent before it plus
  /// the very last type the user chose, however long ago that
  /// was. Falls back to [mainTypes] when nothing is remembered.
  static List<ParcelType> tilesForNewParcel(List<ParcelType> strip) {
    if (strip.isEmpty) return List.of(mainTypes);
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
    this.tileTypes = ParcelType.mainTypes,
  });

  /// Stable identity for widget keys — never reused within a draft.
  final int id;
  final ParcelType type;

  /// The type tiles shown in this parcel's card, before the
  /// trailing «أخرى» tile. Starts as the remembered strip's last
  /// three; a type picked from the «أخرى» list is appended here
  /// so it stays visible beside them in this parcel.
  final List<ParcelType> tileTypes;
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
    List<ParcelType>? tileTypes,
  }) {
    return Parcel(
      id: id,
      type: type ?? this.type,
      description: description ?? this.description,
      itemCount: itemCount ?? this.itemCount,
      isFragile: isFragile ?? this.isFragile,
      hasChemicals: hasChemicals ?? this.hasChemicals,
      tileTypes: tileTypes ?? this.tileTypes,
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
  ];
}
