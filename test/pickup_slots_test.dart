import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/pickup_slots.dart';

AvailableDate day(
  String date, {
  String open = '08:00',
  String close = '16:00',
}) => AvailableDate(date: date, weekday: 1, openTime: open, closeTime: close);

void main() {
  group('branch slots from working hours', () {
    test('full day offers morning and afternoon inside branch hours', () {
      final slots = branchSlots(day('2026-12-16'));
      expect(slots.map((s) => s.slot), [
        PickupTimeSlot.morning,
        PickupTimeSlot.afternoon,
      ]);
      expect(slots[0].label, '8 ص - 12 م');
      expect(slots[1].label, '12 م - 4 م');
      expect(branchHoursLabel(day('2026-12-16')), '8 ص - 4 م');
    });

    test('morning-only branch offers no afternoon slot', () {
      final slots = branchSlots(day('2026-12-16', close: '11:00'));
      expect(slots, hasLength(1));
      expect(slots.single.slot, PickupTimeSlot.morning);
      expect(slots.single.label, '8 ص - 11 ص');
    });

    test('afternoon-only branch offers no morning slot', () {
      final slots = branchSlots(
        day('2026-12-16', open: '13:00', close: '20:00'),
      );
      expect(slots, hasLength(1));
      expect(slots.single.slot, PickupTimeSlot.afternoon);
      expect(slots.single.label, '1 م - 8 م');
    });

    test('unknown hours fall back to both default slots', () {
      expect(branchSlots(null), hasLength(2));
      expect(branchHoursLabel(null), isNull);
    });
  });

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
}
