// Lightweight date/time formatting (no intl dependency).

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String two(int n) => n.toString().padLeft(2, '0');

/// e.g. "Jun"
String fmtMonthAbbrev(int month) => _months[month - 1];

/// e.g. "June 2026"
String fmtMonthYear(DateTime d) => '${_monthNames[d.month - 1]} ${d.year}';

/// e.g. "Jun 27"
String fmtShortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// e.g. "Sat, Jun 27"
String fmtLongDay(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

/// e.g. "9:05 AM"
String fmtClock(DateTime d) {
  final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final ampm = d.hour < 12 ? 'AM' : 'PM';
  return '$hour12:${two(d.minute)} $ampm';
}

/// e.g. "3h 24m" (or "0h 09m")
String fmtDurationHm(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  return '${h}h ${two(m)}m';
}

/// Running-clock form, e.g. "2:14:07". Negative durations show as zero.
String fmtTimer(Duration d) {
  final seconds = d.isNegative ? 0 : d.inSeconds;
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  return '$h:${two(m)}:${two(s)}';
}

String fmtHours(double h) => h.toStringAsFixed(2);

/// Compact hours for tight spaces, e.g. "8.5" or "8".
String fmtHoursShort(double h) {
  final rounded = (h * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1);
}
