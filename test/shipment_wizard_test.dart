import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_outcome.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/cubit/shipment_wizard_cubit.dart';

void main() {
  group('ShipmentDraft', () {
    test('defaults match the designs', () {
      const draft = ShipmentDraft();
      expect(draft.recipientName, isEmpty); // placeholder, not a value
      expect(draft.parcels, hasLength(1));
      expect(draft.parcels.single.type, ParcelType.documents);
      expect(draft.parcels.single.itemCount, 1);
      expect(draft.parcels.single.isFragile, isTrue);
      expect(draft.parcels.single.hasChemicals, isFalse);
      expect(draft.totalParcels, 1);
      expect(draft.pickupMethod, PickupMethod.anotherAddress);
      expect(draft.pickupCityId, isNull);
      expect(draft.pickupMethod.isHomePickup, isTrue);
      expect(PickupMethod.dropOffAtBranch.isHomePickup, isFalse);
    });

    test('a shipment can hold several parcels', () {
      const draft = ShipmentDraft();
      final two = draft.copyWith(
        parcels: [...draft.parcels, const Parcel(id: 2, itemCount: 4)],
      );
      expect(two.totalParcels, 2);
      expect(two.totalItems, 5);
    });

    test('governorate derives from the branch name', () {
      const draft = ShipmentDraft(pickupBranch: 'فرع تعز - المدينة');
      expect(draft.governorate, 'تعز');
    });

    test('copyWith stores the picked coordinates', () {
      const draft = ShipmentDraft();
      expect(draft.pickupLatitude, isNull);
      final changed = draft.copyWith(
        pickupLatitude: 13.5782,
        pickupLongitude: 44.0216,
      );
      expect(changed.pickupLatitude, 13.5782);
      expect(changed.pickupLongitude, 44.0216);
    });

    test('copyWith changes one field only', () {
      const draft = ShipmentDraft();
      final changed = draft.copyWith(pickupNote: 'اتصل قبل الوصول');
      expect(changed.pickupNote, 'اتصل قبل الوصول');
      expect(changed.recipientName, draft.recipientName);
    });
  });

  group('ShipmentOutcome', () {
    test('labels match the designs', () {
      const outcome = ShipmentOutcome(
        trackingNumber: 'YB-ABC123',
        totalWeightKg: 6.80,
        finalPriceRial: 4500,
      );
      expect(outcome.trackingLabel, 'YB-ABC123');
      expect(outcome.weightLabel, '6.80 كجم');
      expect(outcome.priceLabel, '4,500 ريال');
    });

    test('pre-receipt outcome shows pending, never sample values', () {
      const outcome = ShipmentOutcome();
      // No fabricated defaults: no sample id, count or branch code.
      expect(outcome.trackingNumber, isNull);
      expect(outcome.parcelsCount, isNull);
      expect(outcome.branchConfirmationCode, isEmpty);
      expect(outcome.trackingLabel, isEmpty);
      expect(outcome.totalWeightKg, isNull);
      expect(outcome.finalPriceRial, isNull);
      expect(outcome.weightLabel, 'لم يوزن بعد');
      expect(outcome.priceLabel, 'لم يحسب بعد');
    });
  });

  group('ShipmentWizardCubit', () {
    test('next/back move within bounds and confirm completes', () {
      final cubit = ShipmentWizardCubit();
      cubit.back();
      expect(cubit.state.step, 0);
      cubit.next();
      cubit.next();
      cubit.next();
      expect(cubit.state.step, 3);
      cubit.next();
      expect(cubit.state.step, 3);
      cubit.confirm();
      expect(cubit.state.status.name, 'confirmed');
      cubit.reset();
      expect(cubit.state.step, 0);
    });
  });
  group('ParcelType tile memory', () {
    test('a type picked from «أخرى» REPLACES the first tile', () {
      final tiles = ParcelType.applyChoiceToTiles(
        ParcelType.mainTypeCodes,
        'clothes',
      );
      // Still exactly three tiles — the new type took the first
      // tile's place; nothing was appended, nothing shrank.
      expect(tiles, ['clothes', 'parcel', 'electronics']);
      // A second outside pick replaces the first tile again.
      final again = ParcelType.applyChoiceToTiles(tiles, 'books');
      expect(again, ['books', 'parcel', 'electronics']);
    });

    test('a catalog type with no enum value is a tile too', () {
      final tiles = ParcelType.applyChoiceToTiles(
        ParcelType.mainTypeCodes,
        'glassware',
      );
      expect(tiles, ['glassware', 'parcel', 'electronics']);
    });

    test('picking an already-tiled type keeps the tiles unchanged', () {
      expect(
        ParcelType.applyChoiceToTiles(ParcelType.mainTypeCodes, 'parcel'),
        ParcelType.mainTypeCodes,
      );
      expect(
        ParcelType.applyChoiceToTiles(ParcelType.mainTypeCodes, 'other'),
        ParcelType.mainTypeCodes,
      );
    });

    test('a new parcel starts with the remembered tile set', () {
      expect(
        ParcelType.tilesForNewParcel(const [
          'clothes',
          'parcel',
          'electronics',
        ]),
        ['clothes', 'parcel', 'electronics'],
      );
      expect(ParcelType.tilesForNewParcel(const []), ParcelType.mainTypeCodes);
    });

    test('Parcel copyWith carries tileTypes', () {
      const p = Parcel(id: 7);
      final q = p.copyWith(tileTypes: const ['books']);
      expect(q.tileTypes, ['books']);
      expect(q.id, 7);
    });
  });
}
