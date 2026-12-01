import 'package:flutter_test/flutter_test.dart';
import 'package:shift_tracker/models/shift.dart';
import 'package:shift_tracker/utils/period_summary.dart';
import 'package:shift_tracker/utils/time_utils.dart';

Shift _shift(String id, DateTime start, double hours) => Shift(
      id: id,
      start: start,
      end: start.add(Duration(minutes: (hours * 60).round())),
    );

void main() {
  final period = periodBounds(DateTime(2026, 11, 22), 0);

  group('summarizePeriod', () {
    test('splits hours into week 1 and week 2 at the midpoint', () {
      final shifts = [
        _shift('a', DateTime(2026, 11, 23, 7), 8),
        _shift('b', DateTime(2026, 11, 28, 7), 6),
        _shift('c', DateTime(2026, 11, 29, 7), 4),
      ];

      final summary = summarizePeriod(shifts, period, 1, 80);

      expect(summary.week1, 14);
      expect(summary.week2, 4);
      expect(summary.total, 18);
    });

    test('ignores shifts outside the period', () {
      final shifts = [
        _shift('before', DateTime(2026, 11, 21, 7), 8),
        _shift('after', DateTime(2026, 12, 6, 7), 8),
      ];

      final summary = summarizePeriod(shifts, period, 1, 80);

      expect(summary.total, 0);
    });

    test('counts an in-progress shift up to now', () {
      final shifts = [Shift(id: 'a', start: DateTime(2026, 12, 1, 7))];

      final summary = summarizePeriod(shifts, period, 1, 80,
          now: DateTime(2026, 12, 1, 9, 30));

      expect(summary.week2, 2.5);
    });
  });

  group('PeriodSummary', () {
    test('reports hours left while under the target', () {
      const summary = PeriodSummary(week1: 40, week2: 10, targetHours: 80);

      expect(summary.remaining, 30);
      expect(summary.isOverTarget, isFalse);
      expect(summary.week1Fraction, 0.5);
      expect(summary.week2Fraction, 0.125);
    });

    test('reports hours over once the target is passed', () {
      const summary = PeriodSummary(week1: 50, week2: 50, targetHours: 80);

      expect(summary.remaining, -20);
      expect(summary.isOverTarget, isTrue);
      expect(summary.week1Fraction + summary.week2Fraction, 1);
    });

    test('has an empty bar when there are no hours and no target', () {
      const summary = PeriodSummary(week1: 0, week2: 0, targetHours: 0);

      expect(summary.week1Fraction, 0);
      expect(summary.week2Fraction, 0);
    });
  });
}
