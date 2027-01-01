import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

/// Approved deletion model (2027-01-01): branches/cities/districts/
/// parcel types/prices/shipments are soft-deleted on the server, so
/// a row carrying `deleted_at` must never reappear in a picker,
/// list or search; the shipment delete wording must not claim a
/// permanent hard delete, while the local parcel/photo removal
/// (truly permanent in the form) keeps «حذف نهائي؟».
class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function()> handlers = {};

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => handlers[path]!();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  test('soft-deleted reference rows never reach the pickers', () async {
    final client = _FakeApiClient();
    client.handlers['/customer/reference/cities'] = () => {
      'data': [
        {
          'id': 1,
          'name_ar': 'صنعاء',
          'districts': [
            {'id': 10, 'city_id': 1, 'name_ar': 'التحرير'},
            {
              'id': 11,
              'city_id': 1,
              'name_ar': 'مديرية محذوفة',
              'deleted_at': '2027-01-01T00:00:00Z',
            },
          ],
        },
        {
          'id': 2,
          'name_ar': 'مدينة محذوفة',
          'deleted_at': '2027-01-01T00:00:00Z',
          'districts': <Object?>[],
        },
      ],
    };
    client.handlers['/customer/reference/branches'] = () => {
      'data': [
        {'id': 5, 'name': 'فرع التحرير'},
        {'id': 6, 'name': 'فرع محذوف', 'deleted_at': '2027-01-01T00:00:00Z'},
      ],
    };
    final api = CustomerApiService(client);

    final cities = await api.getCities(forceRefresh: true);
    expect(cities.map((c) => c.id), [1]);
    expect(cities.single.districts.map((d) => d.id), [10]);

    final branches = await api.getBranches(forceRefresh: true);
    expect(branches.map((b) => b.id), [5]);
  });

  test('a soft-deleted district is dropped from the city payload', () {
    final city = ReferenceCity.fromJson({
      'id': 1,
      'name_ar': 'صنعاء',
      'districts': [
        {'id': 10, 'city_id': 1, 'name_ar': 'التحرير'},
        {
          'id': 11,
          'city_id': 1,
          'name_ar': 'محذوفة',
          'deleted_at': '2027-01-01T00:00:00Z',
        },
      ],
    });
    expect(city.districts.map((d) => d.id), [10]);
  });

  test('shipment delete wording is soft; parcel/photo stay permanent', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(ar.shipmentDeleteConfirmTitle, 'حذف الشحنة؟');
    expect(ar.shipmentDeleteConfirmBody, contains('لن تظهر في حسابك'));
    expect(ar.shipmentDeleteConfirmBody, isNot(contains('نهائياً')));
    expect(ar.shipmentDeletedMsg, 'تم حذف الشحنة.');
    expect(ar.permanentDeleteConfirmTitle, 'حذف نهائي؟');
    expect(ar.parcelDeleteConfirmBody, contains('نهائياً'));
    expect(ar.photoDeleteConfirmBody, contains('نهائياً'));

    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.shipmentDeleteConfirmBody, isNot(contains('permanently')));
    expect(en.permanentDeleteConfirmTitle, 'Delete permanently?');
  });
}
