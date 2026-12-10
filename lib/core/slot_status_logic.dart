import '../models/proof_record.dart';
import '../models/timetable_slot.dart';

/// Formats a [DateTime] as `YYYY-MM-DD` in local time.
String formatDateKey(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Builds a deterministic record ID for a slot on a given date.
String buildRecordId(String dateKey, String slotId) => '${dateKey}_$slotId';

/// Minutes since midnight for [dt] in local time.
int minutesSinceMidnight(DateTime dt) => dt.hour * 60 + dt.minute;

/// Returns true if [time] falls within `[startMinutes - earlyMinutes, endMinutes]`
/// on [slot.dayOfWeek].
bool isWithinSlotWindow(
  TimetableSlot slot,
  DateTime time, {
  int earlyMinutes = 15,
}) {
  if (time.weekday != slot.dayOfWeek) return false;
  final nowMins = minutesSinceMidnight(time);
  return nowMins >= (slot.startMinutes - earlyMinutes) &&
      nowMins <= slot.endMinutes;
}

/// Computes the effective display [SlotStatus] for [slot] on [date] at [now].
SlotStatus computeSlotStatus({
  required TimetableSlot slot,
  required DateTime date,
  required DateTime now,
  ProofRecord? record,
}) {
  if (record != null) return record.status;

  final slotDay = DateTime(date.year, date.month, date.day);
  final today = DateTime(now.year, now.month, now.day);

  if (slotDay.isAfter(today)) return SlotStatus.upcoming;
  if (slotDay.isBefore(today)) return SlotStatus.absentNoProof;

  final nowMins = minutesSinceMidnight(now);
  if (nowMins < slot.startMinutes) return SlotStatus.upcoming;
  if (nowMins <= slot.endMinutes) return SlotStatus.inProgress;
  return SlotStatus.absentNoProof;
}
