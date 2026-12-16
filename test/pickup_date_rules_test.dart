import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/pickup_date_rules.dart';

AvailableDate day(String date) => AvailableDate(
  date: date,
  weekday: 1,
  openTime: '08:00',
  closeTime: '16:00',
);

void main() {
  group("Ahmed's pickup date rules", () {
    final today = DateTime(2026, 12, 15);
    final available = [day('2026-12-15'), day('2026-12-16'), day('2026-12-17')];

    test('past date is rejected', () {
      expect(
        pickupDateProblem(DateTime(2026, 12, 14), available, today: today),
        PickupDateProblem.past,
      );
    });

    test('holiday / non-working day (absent from available) is rejected', () {
      expect(
        pickupDateProblem(DateTime(2026, 12, 18), available, today: today),
        PickupDateProblem.unavailable,
      );
    });

    test('open working day is accepted', () {
      expect(
        pickupDateProblem(DateTime(2026, 12, 16), available, today: today),
        isNull,
      );
      expect(pickupDateProblem(today, available, today: today), isNull);
    });

    test('no date is unavailable', () {
      expect(
        pickupDateProblem(null, available, today: today),
        PickupDateProblem.unavailable,
      );
    });
  });

  group('map suggestion matching against the catalog', () {
    const cities = [
      ReferenceCity(
        id: 1,
        nameAr: 'تعز',
        nameEn: 'Taiz',
        districts: [
          ReferenceDistrict(id: 11, cityId: 1, nameAr: 'المعافر'),
          ReferenceDistrict(id: 12, cityId: 1, nameAr: 'صبر الموادم'),
        ],
      ),
      ReferenceCity(
        id: 2,
        nameAr: 'الحديدة',
        nameEn: 'Al Hudaydah',
        districts: [ReferenceDistrict(id: 21, cityId: 2, nameAr: 'الحالي')],
      ),
    ];

    test('governorate prefix from Nominatim still matches', () {
      expect(matchCatalogCity(cities, 'محافظة تعز')?.id, 1);
      expect(matchCatalogCity(cities, 'تعز')?.id, 1);
    });

    test('ة/ه and English names match', () {
      expect(matchCatalogCity(cities, 'الحديده')?.id, 2);
      expect(matchCatalogCity(cities, 'Taiz')?.id, 1);
    });

    test('district prefix from Nominatim still matches', () {
      final taiz = cities.first;
      expect(matchCatalogDistrict(taiz, 'مديرية المعافر')?.id, 11);
      expect(matchCatalogDistrict(taiz, 'صبر الموادم')?.id, 12);
    });

    test('unknown names match nothing — dropdown stays authoritative', () {
      expect(matchCatalogCity(cities, 'قرية مجهولة'), isNull);
      expect(matchCatalogCity(cities, null), isNull);
      expect(matchCatalogDistrict(cities.first, 'الحالي'), isNull);
    });
  });
}
