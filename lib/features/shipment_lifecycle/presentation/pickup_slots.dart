import '../../../core/services/reference_models.dart';
import '../domain/entities/shipment_draft.dart';

/// Pickup time slots derived from the selected branch's working
/// hours for the chosen date (Ahmed: «الفترات الزمنية يجب أن تظهر
/// فترة دوام الفرع»). Morning runs open→noon, afternoon noon→close;
/// a half outside branch hours is not offered. Without branch
/// hours (dates not loaded yet) both halves show with their
/// default labels.
class BranchSlot {
  const BranchSlot(this.slot, this.label);

  final PickupTimeSlot slot;

  /// e.g. «8 ص - 12 م» from the branch's actual hours.
  final String label;
}

int? _hourOf(String? hhmm) {
  if (hhmm == null) return null;
  final parts = hhmm.split(':');
  if (parts.isEmpty) return null;
  return int.tryParse(parts.first);
}

String formatBranchHour(int hour) {
  if (hour == 0) return '12 ص';
  if (hour < 12) return '$hour ص';
  if (hour == 12) return '12 م';
  return '${hour - 12} م';
}

/// «8 ص - 4 م» for a branch day, or null when hours are unknown.
String? branchHoursLabel(AvailableDate? day) {
  final open = _hourOf(day?.openTime);
  final close = _hourOf(day?.closeTime);
  if (open == null || close == null) return null;
  return '${formatBranchHour(open)} - ${formatBranchHour(close)}';
}

List<BranchSlot> branchSlots(AvailableDate? day) {
  final open = _hourOf(day?.openTime);
  final close = _hourOf(day?.closeTime);
  if (open == null || close == null || close <= open) {
    return const [
      BranchSlot(PickupTimeSlot.morning, '8 ص - 12 م'),
      BranchSlot(PickupTimeSlot.afternoon, '12 م - 4 م'),
    ];
  }
  final slots = <BranchSlot>[];
  if (open < 12) {
    final end = close < 12 ? close : 12;
    slots.add(
      BranchSlot(
        PickupTimeSlot.morning,
        '${formatBranchHour(open)} - ${formatBranchHour(end)}',
      ),
    );
  }
  if (close > 12) {
    final start = open > 12 ? open : 12;
    slots.add(
      BranchSlot(
        PickupTimeSlot.afternoon,
        '${formatBranchHour(start)} - ${formatBranchHour(close)}',
      ),
    );
  }
  return slots.isEmpty
      ? const [BranchSlot(PickupTimeSlot.morning, '8 ص - 12 م')]
      : slots;
}

/// Ahmed's pickup-date rules: not in the past, not a holiday, not
/// a branch non-working day. The backend available-dates list
/// already excludes holidays + closed days, so membership in it
/// (when loaded) is the holiday/working-day check.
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
