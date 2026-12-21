import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';

/// Pre-receipt model (Ahmed 2026-12-20/21, backend PR #86):
/// while a shipment is still with the sender it has NO sender
/// branch, NO weight and NO price — the customer app must never
/// fabricate 1 kg, 0, or a guessed branch/city.
void main() {
  group('RemoteShipment.fromJson pre-receipt nulls', () {
    final shipment = RemoteShipment.fromJson({
      'id': 7,
      'tracking_number': 'YB-7',
      'status': 'awaiting_pickup',
      'recipient_name': 'المستلم',
      'recipient_phone': '771234567',
      'sender_branch': null,
      'receiver_branch': {'id': 3, 'name': 'فرع تعز - المدينة'},
      'pickup_branch_name': null,
      'pickup_address': 'شارع جمال',
      'total_weight': null,
      'total_price': null,
      'parcels': [
        {
          'type_code': 'box',
          'description': '',
          'item_count': 2,
          'weight': null,
        },
      ],
    });

    test('weight and price stay null, never 0', () {
      expect(shipment.totalWeight, isNull);
      expect(shipment.totalPrice, isNull);
      expect(shipment.parcels.single.weight, isNull);
    });

    test('route says not yet at sender branch, no guessed city/address', () {
      expect(shipment.senderBranchName, isNull);
      expect(
        shipment.routeLabel,
        'لم تصل إلى فرع الإرسال بعد ← فرع تعز - المدينة',
      );
      expect(shipment.routeLabel, isNot(contains('صنعاء')));
      expect(shipment.routeLabel, isNot(contains('شارع جمال')));
    });

    test('edit payload parcels carry no weight', () {
      final json = shipment.parcels.single.toUpdateJson();
      expect(json.containsKey('weight'), isFalse);
    });
  });

  test('create payload sends no parcel weight and no sender branch', () {
    final body = CustomerApiService.buildCreateShipmentBody(
      const ShipmentDraft(
        recipientName: 'محمد عبدالله',
        recipientPhone: '777123456',
        pickupBranch: 'فرع تعز - المدينة',
        pickupBranchId: 3,
      ),
    );
    expect(body.containsKey('sender_branch_id'), isFalse);
    final parcels = body['parcels'] as List;
    expect(parcels, isNotEmpty);
    for (final parcel in parcels) {
      expect((parcel as Map).containsKey('weight'), isFalse);
    }
  });

  test('weighed/priced shipment keeps its real values', () {
    final shipment = RemoteShipment.fromJson({
      'id': 8,
      'tracking_number': 'YB-8',
      'status': 'at_source_branch',
      'recipient_name': 'المستلم',
      'recipient_phone': '771234567',
      'sender_branch': {'id': 1, 'name': 'فرع صنعاء - المدينة'},
      'receiver_branch': {'id': 3, 'name': 'فرع تعز - المدينة'},
      'total_weight': 2.5,
      'total_price': 3500,
    });
    expect(shipment.totalWeight, 2.5);
    expect(shipment.totalPrice, 3500);
    expect(shipment.routeLabel, 'فرع صنعاء - المدينة ← فرع تعز - المدينة');
  });
}
