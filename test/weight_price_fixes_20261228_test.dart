import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/core/utils/formatters.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_outcome.dart';

Map<String, dynamic> shipmentJson(Map<String, dynamic> extra) => {
  'id': 7,
  'tracking_number': 'YB-7',
  'status': 'at_source_branch',
  'recipient_name': 'محمد',
  'recipient_phone': '771234567',
  ...extra,
};

void main() {
  group('decimal-string parsing (no crash)', () {
    test('weight/price/parcel/fee strings parse', () {
      final s = RemoteShipment.fromJson(
        shipmentJson({
          'total_weight': '2.50',
          'total_price': '2500.50',
          'delivery_fee': '300.00',
          'parcels_count': '2',
          'parcels': [
            {'description': 'أ', 'item_count': '3', 'weight': '1.25'},
            {'description': 'ب', 'item_count': 1, 'weight': '1.25'},
          ],
        }),
      );
      expect(s.totalWeight, 2.5);
      expect(s.totalPrice, 2500.5);
      expect(s.deliveryFee, 300);
      expect(s.parcelsCount, 2);
      expect(s.parcels.first.weight, 1.25);
      expect(s.parcels.first.itemCount, 3);
      expect(s.weightLabel, '2.50 كجم');
      expect(s.priceLabel, '2,500.50 ريال');
    });

    test('price rows and branch delivery price strings parse', () {
      final row = ShippingPriceRow.fromJson({
        'source_city_id': 1,
        'destination_city_id': 2,
        'price': '1500.00',
        'price_per_kg': '500.50',
      });
      expect(row.price, 1500);
      expect(row.pricePerKg, 500.5);
      final branch = ReferenceBranch.fromJson({
        'id': 1,
        'name': 'فرع',
        'delivery_price': '700.00',
      });
      expect(branch.deliveryPrice, 700);
    });

    test('garbage values become null, never throw', () {
      final s = RemoteShipment.fromJson(
        shipmentJson({
          'total_weight': 'abc',
          'total_price': '',
          'delivery_fee': null,
          'parcels': [
            {'description': '', 'weight': 'x'},
          ],
        }),
      );
      expect(s.effectiveTotalWeight, isNull);
      expect(s.effectiveTotalPrice, isNull);
      expect(s.deliveryFee, isNull);
      expect(s.parcels.single.weight, isNull);
    });
  });

  group('zero means pending, everywhere', () {
    test('zero totals/parcel/fee read as not weighed/not calculated', () {
      final s = RemoteShipment.fromJson(
        shipmentJson({
          'total_weight': '0.00',
          'total_price': 0,
          'delivery_fee': '0.00',
          'parcels': [
            {'description': '', 'weight': '0.00'},
          ],
        }),
      );
      expect(s.totalWeight, isNull);
      expect(s.totalPrice, isNull);
      expect(s.deliveryFee, isNull);
      expect(s.weightLabel, 'لم يوزن بعد');
      expect(s.priceLabel, 'لم يحسب بعد');
    });

    test('hand-built zero outcome shows pending', () {
      const outcome = ShipmentOutcome(totalWeightKg: 0, finalPriceRial: 0);
      expect(outcome.weightValue, isNull);
      expect(outcome.priceValue, isNull);
      expect(outcome.weightLabel, 'لم يوزن بعد');
      expect(outcome.priceLabel, 'لم يحسب بعد');
    });

    test('zero price row is not priced', () {
      final row = ShippingPriceRow.fromJson({
        'source_city_id': 1,
        'destination_city_id': 2,
        'price': '0.00',
        'price_per_kg': 0,
      });
      expect(row.price, isNull);
      expect(row.pricePerKg, isNull);
    });
  });

  group('total fallback = sum of parcel weights', () {
    test('partial parcel weights never dress as the total', () {
      final s = RemoteShipment.fromJson(
        shipmentJson({
          'total_weight': null,
          'parcels': [
            {'description': 'أ', 'weight': '1.10'},
            {'description': 'ب', 'weight': 2.2},
            {'description': 'ج', 'weight': null},
          ],
        }),
      );
      expect(s.effectiveTotalWeight, isNull);
      expect(s.weightLabel, 'لم يوزن بعد');
    });

    test('all parcels weighed: sum is the total (2dp)', () {
      final s = RemoteShipment.fromJson(
        shipmentJson({
          'total_weight': null,
          'parcels': [
            {'description': 'أ', 'weight': '1.10'},
            {'description': 'ب', 'weight': 2.2},
          ],
        }),
      );
      expect(s.effectiveTotalWeight, closeTo(3.3, 1e-9));
      expect(s.weightLabel, '3.30 كجم');
    });

    test('real total wins over parcel sum', () {
      final s = RemoteShipment.fromJson(
        shipmentJson({
          'total_weight': '5.00',
          'parcels': [
            {'description': 'أ', 'weight': '1.00'},
          ],
        }),
      );
      expect(s.effectiveTotalWeight, 5);
    });
  });

  group('parcel count never fabricated', () {
    test('missing count and no parcels -> null', () {
      final s = RemoteShipment.fromJson(shipmentJson({}));
      expect(s.parcelsCount, isNull);
    });

    test('zero count with parcels -> parcel rows count', () {
      final s = RemoteShipment.fromJson(
        shipmentJson({
          'parcels_count': 0,
          'parcels': [
            {'description': 'أ'},
            {'description': 'ب'},
          ],
        }),
      );
      expect(s.parcelsCount, 2);
    });

    test('zero count and no parcels -> null, not 0 or 1', () {
      final s = RemoteShipment.fromJson(shipmentJson({'parcels_count': '0'}));
      expect(s.parcelsCount, isNull);
    });
  });

  group('formatters', () {
    test('weight 2dp, price grouped with 2dp when fractional', () {
      expect(Formatters.weightValue(2.5), '2.50');
      expect(Formatters.weightValue(0), isNull);
      expect(Formatters.priceValue(2500), '2,500');
      expect(Formatters.priceValue(2500.5), '2,500.50');
      expect(Formatters.priceValue(0), isNull);
      expect(Formatters.positiveDecimal('2.50'), 2.5);
      expect(Formatters.positiveDecimal('0.00'), isNull);
      expect(Formatters.positiveCount('3'), 3);
      expect(Formatters.positiveCount(0), isNull);
    });
  });
}
