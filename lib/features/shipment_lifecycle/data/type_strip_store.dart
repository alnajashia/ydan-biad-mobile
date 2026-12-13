import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/parcel.dart';

/// Persists the remembered parcel-type tile set (see
/// [ParcelType.applyChoiceToTiles]) so a new parcel — even in a
/// later session — starts with the same three tiles the user's
/// last parcel showed, however long ago that was.
///
/// The strip stores catalog *codes* (e.g. `documents`,
/// `electronics`, or an admin-approved custom code), not enum
/// names, so a custom type stays a tile after it is approved.
class TypeStripStore {
  static const _key = 'parcel_type_strip';

  Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final names = prefs.getStringList(_key);
    if (names == null || names.isEmpty) {
      return List.of(ParcelType.mainTypeCodes);
    }
    final codes = <String>[];
    for (final name in names) {
      if (name.isNotEmpty && name != 'other' && !codes.contains(name)) {
        codes.add(name);
      }
    }
    return codes.isEmpty ? List.of(ParcelType.mainTypeCodes) : codes;
  }

  Future<void> save(List<String> strip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, strip);
  }
}
