import 'dart:math' as math;

import '../models/shift.dart';
import 'time_utils.dart';

/// Hours worked in one pay period, measured against the user's target.
class PeriodSummary {
  final double week1;
  final double week2;
  final int targetHours;

  const PeriodSummary({
    required this.week1,
    required this.week2,
    required this.targetHours,
  });

  double get total => week1 + week2;

  /// Hours still to work to reach the target; negative once it is passed.
  double get remaining => targetHours - total;

  bool get isOverTarget => remaining < 0;

  /// The length the progress bar stands for: the target, or the total once
  /// the total has passed it.
  double get _scale => math.max(total, targetHours.toDouble());

  /// Share of the progress bar taken by week 1 (0 to 1).
  double get week1Fraction => _scale <= 0 ? 0 : week1 / _scale;

  /// Share of the progress bar taken by week 2 (0 to 1).
  double get week2Fraction => _scale <= 0 ? 0 : week2 / _scale;
}

/// Totals for [period], split at its midpoint into week 1 and week 2.
PeriodSummary summarizePeriod(
  List<Shift> shifts,
  PayPeriod period,
  int rounding,
  int targetHours, {
  DateTime? now,
}) {
  return PeriodSummary(
    week1: hoursInRange(shifts, period.start, period.midpoint, rounding,
        now: now),
    week2:
        hoursInRange(shifts, period.midpoint, period.end, rounding, now: now),
    targetHours: targetHours,
  );
}
