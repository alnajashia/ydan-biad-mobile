import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/parcel.dart';

/// Persists the remembered parcel-type tile set (see
/// [ParcelType.applyChoiceToTiles]) so a new parcel — even in a
/// later session — starts with the same three tiles the user's
/// last parcel showed, however long ago that was.
class TypeStripStore {
  static const _key = 'parcel_type_strip';

  Future<List<ParcelType>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final names = prefs.getStringList(_key);
    if (names == null || names.isEmpty) return List.of(ParcelType.mainTypes);
    final types = <ParcelType>[];
    for (final name in names) {
      for (final t in ParcelType.values) {
        if (t.name == name && t != ParcelType.other && !types.contains(t)) {
          types.add(t);
        }
      }
    }
    return types.isEmpty ? List.of(ParcelType.mainTypes) : types;
  }

  Future<void> save(List<ParcelType> strip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [for (final t in strip) t.name]);
  }
}
