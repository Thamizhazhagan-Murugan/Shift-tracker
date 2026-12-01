import '../models/shift.dart';

/// The shift that is still in progress, if any.
Shift? activeShift(List<Shift> shifts) {
  for (final s in shifts) {
    if (s.inProgress) return s;
  }
  return null;
}

/// A new list with a shift starting at [now] added to the end.
List<Shift> punchIn(List<Shift> shifts, DateTime now) => [
      ...shifts,
      Shift(id: now.microsecondsSinceEpoch.toString(), start: now),
    ];

/// A new list where every in-progress shift ends at [now].
List<Shift> punchOut(List<Shift> shifts, DateTime now) => [
      for (final s in shifts) s.inProgress ? s.copyWith(end: now) : s,
    ];

/// A new list without the shift [id]. Undoes a punch-in.
List<Shift> removeShift(List<Shift> shifts, String id) =>
    shifts.where((s) => s.id != id).toList();

/// A new list where the shift [id] is in progress again. Undoes a punch-out.
List<Shift> reopenShift(List<Shift> shifts, String id) => [
      for (final s in shifts) s.id == id ? s.reopened() : s,
    ];

/// A new list where the shift with the same id as [updated] is replaced.
List<Shift> replaceShift(List<Shift> shifts, Shift updated) => [
      for (final s in shifts) s.id == updated.id ? updated : s,
    ];

/// Shifts that start inside [start, end), newest first.
List<Shift> shiftsStartingIn(
    List<Shift> shifts, DateTime start, DateTime end) {
  final list = shifts
      .where((s) => !s.start.isBefore(start) && s.start.isBefore(end))
      .toList()
    ..sort((a, b) => b.start.compareTo(a.start));
  return list;
}
