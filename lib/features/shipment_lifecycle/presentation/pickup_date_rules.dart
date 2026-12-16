import '../../../core/services/reference_models.dart';

/// Ahmed's pickup-date rules: not in the past, not a holiday, not
/// a branch non-working day. The backend available-dates list
/// already excludes holidays + closed days, so membership in it
/// (when loaded) is the holiday/working-day check. There is no
/// time slot — the system has one period only.
enum PickupDateProblem { past, unavailable }

PickupDateProblem? pickupDateProblem(
  DateTime? date,
  List<AvailableDate> availableDates, {
  DateTime? today,
}) {
  if (date == null) return PickupDateProblem.unavailable;
  final now = today ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final todayOnly = DateTime(now.year, now.month, now.day);
  if (day.isBefore(todayOnly)) return PickupDateProblem.past;
  if (availableDates.isNotEmpty &&
      !availableDates.any((d) => d.asDateTime == day)) {
    return PickupDateProblem.unavailable;
  }
  return null;
}

/// Normalizes an Arabic place name for comparison between the map
/// reverse-geocoder (Nominatim) and our catalog: strips the
/// «محافظة»/«مديرية»/«مدينة» prefixes Nominatim adds, unifies
/// ة/ه and ي/ى and hamza forms, drops diacritics and extra spaces.
String normalizePlaceName(String name) {
  var s = name.trim();
  for (final prefix in const ['محافظة ', 'مديرية ', 'مدينة ']) {
    if (s.startsWith(prefix)) s = s.substring(prefix.length).trim();
  }
  s = s
      .replaceAll(RegExp(r'[ً-ٰٟ]'), '')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[إأآ]'), 'ا')
      .replaceAll(RegExp(r'\s+'), ' ');
  return s;
}

bool _nameMatches(String? candidate, String catalogNameAr, String? nameEn) {
  if (candidate == null || candidate.trim().isEmpty) return false;
  final c = normalizePlaceName(candidate);
  if (c.isEmpty) return false;
  if (c == normalizePlaceName(catalogNameAr)) return true;
  return nameEn != null &&
      candidate.trim().toLowerCase() == nameEn.trim().toLowerCase();
}

/// Matches the map's suggested city name against the catalog.
/// Returns null when nothing matches — the user then picks from
/// the dropdown himself (the dropdown is authoritative; Yemen's
/// OpenStreetMap coverage is incomplete, so the suggestion is a
/// convenience, never a decision).
ReferenceCity? matchCatalogCity(List<ReferenceCity> cities, String? name) {
  for (final city in cities) {
    if (_nameMatches(name, city.nameAr, city.nameEn)) return city;
  }
  return null;
}

/// Matches the map's suggested district name within [city].
ReferenceDistrict? matchCatalogDistrict(ReferenceCity city, String? name) {
  for (final district in city.districts) {
    if (_nameMatches(name, district.nameAr, district.nameEn)) return district;
  }
  return null;
}
