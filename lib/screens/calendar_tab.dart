import 'package:flutter/cupertino.dart';

import '../models/shift.dart';
import '../theme/app_theme.dart';
import '../utils/calendar_grid.dart';
import '../utils/format.dart';
import '../utils/time_utils.dart';
import '../widgets/app_nav_bar.dart';
import '../widgets/directional_switcher.dart';
import '../widgets/group_card.dart';
import '../widgets/month_grid.dart';
import '../widgets/shift_list.dart';

/// Month calendar shaded by hours worked. Tap a day to see and edit that
/// day's shifts, or add one to it.
class CalendarTab extends StatefulWidget {
  final List<Shift> shifts;
  final int rounding;
  final void Function(Shift) onEditShift;
  final void Function(DateTime day) onAddOnDay;

  const CalendarTab({
    super.key,
    required this.shifts,
    required this.rounding,
    required this.onEditShift,
    required this.onAddOnDay,
  });

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  late DateTime _month;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final today = dayKey(DateTime.now());
    _month = monthStart(today);
    _selectedDay = today;
  }

  void _showMonth(int offset) {
    setState(() => _month = addMonths(_month, offset));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final now = DateTime.now();
    final byDay = hoursByDay(widget.shifts, widget.rounding, now: now);
    final monthTotal = hoursInRange(
        widget.shifts, _month, addMonths(_month, 1), widget.rounding,
        now: now);
    final dayShifts = widget.shifts
        .where((s) => dayKey(s.start) == _selectedDay)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final dayTotal =
        hoursOnDay(widget.shifts, _selectedDay, widget.rounding, now: now);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      child: CustomScrollView(
        slivers: [
          const AppNavBar(title: 'Calendar'),
          SliverToBoxAdapter(
            child: GroupCard(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fmtMonthYear(_month),
                                style: TextStyle(
                                  color: colors.label,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${fmtHours(monthTotal)} hours',
                                style: TextStyle(
                                  color: colors.secondaryLabel,
                                  fontSize: 15,
                                  fontFeatures: tabularFigures,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconAction(
                          icon: CupertinoIcons.chevron_left,
                          label: 'Previous month',
                          onPressed: () => _showMonth(-1),
                        ),
                        IconAction(
                          icon: CupertinoIcons.chevron_right,
                          label: 'Next month',
                          onPressed: () => _showMonth(1),
                        ),
                      ],
                    ),
                  ),
                  DirectionalSwitcher(
                    position: _month.year * DateTime.monthsPerYear +
                        _month.month,
                    child: MonthGrid(
                      month: _month,
                      hoursByDay: byDay,
                      selectedDay: _selectedDay,
                      today: now,
                      onSelect: (day) => setState(() => _selectedDay = day),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SectionHeader(
              title: fmtLongDay(_selectedDay),
              trailing: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  '${fmtHours(dayTotal)} h',
                  style: TextStyle(
                    color: colors.secondaryLabel,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: ShiftList(
              shifts: dayShifts,
              rounding: widget.rounding,
              now: now,
              showDay: false,
              emptyText: 'No shifts on this day.',
              onTap: widget.onEditShift,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(pagePadding, 12, pagePadding, 0),
              child: CupertinoButton(
                color: colors.card,
                borderRadius: BorderRadius.circular(cardRadius),
                onPressed: () => widget.onAddOnDay(_selectedDay),
                child: Text(
                  'Add a shift on this day',
                  style: TextStyle(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: bottomInset + 24)),
        ],
      ),
    );
  }
}
