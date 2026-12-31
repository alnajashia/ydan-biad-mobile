import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';

Map<String, dynamic> base(Map<String, dynamic> extra) => {
  'id': 42,
  'status': 'awaiting_pickup',
  'recipient_name': 'محمد',
  'recipient_phone': '771234567',
  ...extra,
};

void main() {
  test('missing tracking number never shows the database id', () {
    final s = RemoteShipment.fromJson(base({}));
    expect(s.trackingNumber, isEmpty);
    expect(s.displayTrackingNumber, 'رمز الشحنة غير متوفر بعد');
    expect(s.displayTrackingNumber, isNot(contains('42')));
  });

  test('partial parcel weights are not dressed as the total', () {
    final partial = RemoteShipment.fromJson(
      base({
        'parcels_count': 2,
        'parcels': [
          {'description': 'أ', 'item_count': 1, 'weight': '1.25'},
          {'description': 'ب', 'item_count': 1, 'weight': null},
        ],
      }),
    );
    expect(partial.effectiveTotalWeight, isNull);
    expect(partial.weightLabel, 'لم يوزن بعد');

    final allWeighed = RemoteShipment.fromJson(
      base({
        'parcels_count': 2,
        'parcels': [
          {'description': 'أ', 'item_count': 1, 'weight': '1.25'},
          {'description': 'ب', 'item_count': 1, 'weight': '2.25'},
        ],
      }),
    );
    expect(allWeighed.effectiveTotalWeight, 3.5);
  });

  test('prepaid home-delivery fee shows its amount', () {
    final s = RemoteShipment.fromJson(
      base({
        'sender_pays_home_delivery': true,
        'home_delivery_prepaid_fee': '700.00',
        'home_delivery_fee': 0,
      }),
    );
    expect(s.homeDeliveryFeeLabel, '700 ريال — مدفوعة من المرسل');
  });

  test('dashboard shipping count includes out-for-delivery', () {
    final d = CustomerDashboardData.fromJson({
      'stats': {
        'awaiting_pickup': 1,
        'to_source_branch': 2,
        'in_transit': 3,
        'out_for_delivery': 4,
        'at_source_branch': 5,
        'at_destination_branch': 6,
        'delivered': 7,
      },
      'latest_shipments': [],
    });
    expect(d.inTransit, 9);
    expect(d.atBranch, 11);
    expect(d.delivered, 7);
    expect(d.pending, 1);
  });
}
