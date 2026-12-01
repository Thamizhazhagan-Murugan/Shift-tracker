import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';
import '../utils/calendar_grid.dart';
import '../utils/format.dart';
import '../utils/time_utils.dart';

/// A Sunday-first month grid. Days with hours are shaded: the more hours,
/// the stronger the tint, and each shows its hours under the date.
class MonthGrid extends StatelessWidget {
  static const List<String> _weekdays = [
    'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat',
  ];

  final DateTime month;
  final Map<DateTime, double> hoursByDay;
  final DateTime selectedDay;
  final DateTime today;
  final void Function(DateTime day) onSelect;

  const MonthGrid({
    super.key,
    required this.month,
    required this.hoursByDay,
    required this.selectedDay,
    required this.today,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final cells = monthCells(month);
    return Column(
      children: [
        Row(
          children: [
            for (final name in _weekdays)
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var row = 0; row < cells.length; row += daysPerWeek)
          Row(
            children: [
              for (final day in cells.sublist(row, row + daysPerWeek))
                Expanded(
                  child: day == null
                      ? const SizedBox(height: _DayCell.height)
                      : _DayCell(
                          day: day,
                          hours: hoursByDay[day] ?? 0,
                          selected: day == dayKey(selectedDay),
                          isToday: day == dayKey(today),
                          onTap: () => onSelect(day),
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  static const double height = 56;
  static const double _fullShadeHours = 10;
  static const double _minShade = 0.12;
  static const double _maxShade = 0.42;

  final DateTime day;
  final double hours;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.hours,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final worked = hours > 0;
    final shade = _minShade +
        (_maxShade - _minShade) * math.min(hours, _fullShadeHours) /
            _fullShadeHours;
    final Border? border;
    if (selected) {
      border = Border.all(color: colors.accent, width: 2);
    } else if (isToday) {
      border = Border.all(color: colors.secondaryLabel);
    } else {
      border = null;
    }
    return Semantics(
      button: true,
      selected: selected,
      label: '${fmtLongDay(day)}, ${fmtHours(hours)} hours',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: ConstrainedBox(
            // A minimum, not a fixed height, so large text sizes still fit.
            constraints: const BoxConstraints(minHeight: height - 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: worked ? colors.accent.withValues(alpha: shade) : null,
                border: border,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      color: colors.label,
                      fontSize: 16,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                  Text(
                    // A blank line keeps the date at the same height on
                    // days with no hours.
                    worked ? fmtHoursShort(hours) : '\u00A0',
                    style: TextStyle(
                      color: colors.label,
                      fontSize: 12,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
