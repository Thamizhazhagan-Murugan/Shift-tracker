import 'package:flutter_test/flutter_test.dart';
import 'package:shift_tracker/models/shift.dart';
import 'package:shift_tracker/utils/calendar_grid.dart';
import 'package:shift_tracker/utils/trends.dart';

Shift _shift(String id, DateTime start, int hours) =>
    Shift(id: id, start: start, end: start.add(Duration(hours: hours)));

void main() {
  // Tuesday 1 December 2026.
  final now = DateTime(2026, 12, 1, 12);

  group('trendBuckets', () {
    test('day mode covers the last 14 days and ends today', () {
      final shifts = [_shift('a', DateTime(2026, 12, 1, 7), 4)];

      final buckets = trendBuckets(shifts, TrendMode.day, 1, now);

      expect(buckets, hasLength(trendDayCount));
      expect(buckets.last.label, '1');
      expect(buckets.last.fullLabel, 'Tue, Dec 1');
      expect(buckets.last.hours, 4);
      expect(buckets.first.fullLabel, 'Wed, Nov 18');
    });

    test('week mode groups shifts by Sunday-start weeks', () {
      final shifts = [
        _shift('a', DateTime(2026, 11, 23, 7), 8),
        _shift('b', DateTime(2026, 11, 27, 7), 8),
        _shift('c', DateTime(2026, 11, 30, 7), 5),
      ];

      final buckets = trendBuckets(shifts, TrendMode.week, 1, now);

      expect(buckets, hasLength(trendWeekCount));
      expect(buckets.last.fullLabel, 'Week of Nov 29');
      expect(buckets.last.hours, 5);
      expect(buckets[buckets.length - 2].hours, 16);
    });

    test('month mode ends with the current month', () {
      final shifts = [_shift('a', DateTime(2026, 11, 2, 7), 8)];

      final buckets = trendBuckets(shifts, TrendMode.month, 1, now);

      expect(buckets, hasLength(trendMonthCount));
      expect(buckets.last.fullLabel, 'December 2026');
      expect(buckets[buckets.length - 2].label, 'Nov');
      expect(buckets[buckets.length - 2].hours, 8);
    });
  });

  group('trendStats', () {
    test('averages only the bars that have hours', () {
      const buckets = [
        TrendBucket(label: '1', fullLabel: 'One', hours: 8),
        TrendBucket(label: '2', fullLabel: 'Two', hours: 0),
        TrendBucket(label: '3', fullLabel: 'Three', hours: 4),
      ];

      final stats = trendStats(buckets);

      expect(stats.current, 4);
      expect(stats.average, 6);
      expect(stats.total, 12);
      expect(stats.max, 8);
    });

    test('is all zeros for an empty list', () {
      final stats = trendStats(const []);

      expect(stats.current, 0);
      expect(stats.average, 0);
      expect(stats.total, 0);
    });
  });

  group('monthCells', () {
    test('pads a month that starts midweek to full weeks', () {
      final cells = monthCells(DateTime(2026, 12, 1));

      expect(cells.length % daysPerWeek, 0);
      expect(cells.take(2), [null, null]);
      expect(cells[2], DateTime(2026, 12, 1));
      expect(cells.whereType<DateTime>(), hasLength(31));
    });

    test('adds no leading blanks when the month starts on Sunday', () {
      final cells = monthCells(DateTime(2026, 11, 1));

      expect(cells.first, DateTime(2026, 11, 1));
      expect(cells.whereType<DateTime>(), hasLength(30));
    });
  });

  group('addMonths', () {
    test('rolls over the year in both directions', () {
      expect(addMonths(DateTime(2026, 12, 1), 1), DateTime(2027, 1, 1));
      expect(addMonths(DateTime(2026, 1, 15), -1), DateTime(2025, 12, 1));
    });
  });
}
