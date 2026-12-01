import 'dart:math' as math;

import '../models/shift.dart';
import 'format.dart';
import 'time_utils.dart';

enum TrendMode { day, week, month }

const int trendDayCount = 14;
const int trendWeekCount = 8;
const int trendMonthCount = 6;

/// One bar in the trends chart.
class TrendBucket {
  /// Short label under the bar, e.g. "22" or "11/22".
  final String label;

  /// Full name shown when the bar is selected, e.g. "Week of Nov 22".
  final String fullLabel;
  final double hours;

  const TrendBucket({
    required this.label,
    required this.fullLabel,
    required this.hours,
  });
}

/// Word for one bar in [mode]: "day", "week" or "month".
String trendUnit(TrendMode mode) => switch (mode) {
      TrendMode.day => 'day',
      TrendMode.week => 'week',
      TrendMode.month => 'month',
    };

/// The bars for [mode], oldest first, ending with the period containing [now].
List<TrendBucket> trendBuckets(
  List<Shift> shifts,
  TrendMode mode,
  int rounding,
  DateTime now,
) {
  switch (mode) {
    case TrendMode.day:
      final today = dayKey(now);
      return List.generate(trendDayCount, (i) {
        final day = DateTime(
            today.year, today.month, today.day - (trendDayCount - 1 - i));
        final next = DateTime(day.year, day.month, day.day + 1);
        return TrendBucket(
          label: '${day.day}',
          fullLabel: fmtLongDay(day),
          hours: hoursInRange(shifts, day, next, rounding, now: now),
        );
      });
    case TrendMode.week:
      final thisWeek = weekStart(now);
      return List.generate(trendWeekCount, (i) {
        final ws = DateTime(thisWeek.year, thisWeek.month,
            thisWeek.day - 7 * (trendWeekCount - 1 - i));
        final we = DateTime(ws.year, ws.month, ws.day + 7);
        return TrendBucket(
          label: '${ws.month}/${ws.day}',
          fullLabel: 'Week of ${fmtShortDate(ws)}',
          hours: hoursInRange(shifts, ws, we, rounding, now: now),
        );
      });
    case TrendMode.month:
      return List.generate(trendMonthCount, (i) {
        final ms =
            DateTime(now.year, now.month - (trendMonthCount - 1 - i), 1);
        final me = DateTime(ms.year, ms.month + 1, 1);
        return TrendBucket(
          label: fmtMonthAbbrev(ms.month),
          fullLabel: fmtMonthYear(ms),
          hours: hoursInRange(shifts, ms, me, rounding, now: now),
        );
      });
  }
}

/// Summary numbers shown above the trends chart.
class TrendStats {
  final double current;
  final double average;
  final double total;
  final double max;

  const TrendStats({
    required this.current,
    required this.average,
    required this.total,
    required this.max,
  });
}

/// The average counts only bars with hours, so days off do not drag it down.
TrendStats trendStats(List<TrendBucket> buckets) {
  var total = 0.0;
  var maxHours = 0.0;
  var worked = 0;
  for (final b in buckets) {
    total += b.hours;
    maxHours = math.max(maxHours, b.hours);
    if (b.hours > 0) worked++;
  }
  return TrendStats(
    current: buckets.isEmpty ? 0 : buckets.last.hours,
    average: worked == 0 ? 0 : total / worked,
    total: total,
    max: maxHours,
  );
}
