const int daysPerWeek = 7;

/// First day of the month [count] months away from [month].
DateTime addMonths(DateTime month, int count) =>
    DateTime(month.year, month.month + count, 1);

/// The cells of a Sunday-first month grid for [month]: null for the blank
/// cells before day 1 and after the last day, so the length is always a
/// multiple of seven.
List<DateTime?> monthCells(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final dayCount = DateTime(month.year, month.month + 1, 0).day;
  final leading = first.weekday % daysPerWeek;
  final cells = <DateTime?>[
    for (var i = 0; i < leading; i++) null,
    for (var d = 1; d <= dayCount; d++) DateTime(month.year, month.month, d),
  ];
  while (cells.length % daysPerWeek != 0) {
    cells.add(null);
  }
  return cells;
}
