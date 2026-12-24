import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';

/// Ahmed item 12 (2026-12-24): «الخريطة لا تعمل مثل حق الموصل».
/// The courier map is a plain pin preview; the customer side
/// lost the pin in three places — the saved address never
/// stored it, saved-address pickup never sent it, and editing
/// a shipment dropped it. These tests pin the contract.
void main() {
  test('saved address parses its map point (decimal strings too)', () {
    final address = SavedAddress.fromJson({
      'id': 1,
      'label': 'المنزل',
      'city_id': 1,
      'district_id': 11,
      'address_line': 'حي الجمهوري',
      'latitude': '13.5782000',
      'longitude': 44.0216,
      'is_default': true,
    });
    expect(address.latitude, closeTo(13.5782, 0.000001));
    expect(address.longitude, closeTo(44.0216, 0.000001));
  });

  test('saved address without a point stays null, never invented', () {
    final address = SavedAddress.fromJson({
      'id': 1,
      'label': 'المنزل',
      'address_line': 'حي الجمهوري',
    });
    expect(address.latitude, isNull);
    expect(address.longitude, isNull);
  });

  test('shipment parses the pickup pin so edit can re-send it', () {
    final shipment = RemoteShipment.fromJson({
      'id': 7,
      'tracking_number': 'YB-TEST',
      'status': 'awaiting_pickup',
      'recipient_name': 'محمد',
      'recipient_phone': '777123456',
      'pickup_latitude': '13.5782000',
      'pickup_longitude': '44.0216000',
    });
    expect(shipment.pickupLatitude, closeTo(13.5782, 0.000001));
    expect(shipment.pickupLongitude, closeTo(44.0216, 0.000001));
  });

  test('saved-address pickup sends the pin like «عنوان آخر»', () {
    final body = CustomerApiService.buildCreateShipmentBody(
      const ShipmentDraft(
        recipientName: 'محمد عبدالله',
        recipientPhone: '777123456',
        pickupMethod: PickupMethod.savedAddress,
        pickupPerson: 'أحمد',
        pickupAddress: 'حي الجمهوري',
        registeredCityId: 1,
        registeredDistrictId: 11,
        pickupLatitude: 13.5782,
        pickupLongitude: 44.0216,
      ),
    );
    expect(body['pickup_method'], 'current_address');
    expect(body['pickup_latitude'], 13.5782);
    expect(body['pickup_longitude'], 44.0216);
  });

  test('branch dropoff never sends a pin', () {
    final body = CustomerApiService.buildCreateShipmentBody(
      const ShipmentDraft(
        recipientName: 'محمد عبدالله',
        recipientPhone: '777123456',
        pickupMethod: PickupMethod.dropOffAtBranch,
        registeredCityId: 1,
        pickupLatitude: 13.5782,
        pickupLongitude: 44.0216,
      ),
    );
    expect(body.containsKey('pickup_latitude'), isFalse);
    expect(body.containsKey('pickup_longitude'), isFalse);
  });
}
