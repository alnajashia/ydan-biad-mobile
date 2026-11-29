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
  });

  /// Stable identity for widget keys — never reused within a draft.
  final int id;
  final ParcelType type;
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
  }) {
    return Parcel(
      id: id,
      type: type ?? this.type,
      description: description ?? this.description,
      itemCount: itemCount ?? this.itemCount,
      isFragile: isFragile ?? this.isFragile,
      hasChemicals: hasChemicals ?? this.hasChemicals,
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
  ];
}
