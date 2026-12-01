import 'package:flutter/cupertino.dart';

import '../models/shift.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/time_utils.dart';
import 'group_card.dart';

/// A grouped list of shifts. Tap a row to edit that shift.
class ShiftList extends StatelessWidget {
  final List<Shift> shifts;
  final int rounding;
  final DateTime now;
  final String emptyText;

  /// Show the day as the row title. Off when every row is the same day.
  final bool showDay;
  final void Function(Shift) onTap;

  const ShiftList({
    super.key,
    required this.shifts,
    required this.rounding,
    required this.now,
    required this.emptyText,
    required this.onTap,
    this.showDay = true,
  });

  String _times(Shift shift) {
    final end = shift.end;
    final range = end == null
        ? '${fmtClock(shift.start)} to now'
        : '${fmtClock(shift.start)} to ${fmtClock(end)}';
    return shift.note.isEmpty ? range : '$range, ${shift.note}';
  }

  String _day(Shift shift) =>
      dayKey(shift.start) == dayKey(now) ? 'Today' : fmtLongDay(shift.start);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (shifts.isEmpty) {
      return GroupCard(
        child: SizedBox(
          width: double.infinity,
          child: Text(
            emptyText,
            style: TextStyle(color: colors.secondaryLabel, fontSize: 15),
          ),
        ),
      );
    }
    return GroupCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < shifts.length; i++) ...[
            if (i > 0) const RowDivider(),
            _ShiftRow(
              title: showDay ? _day(shifts[i]) : _times(shifts[i]),
              detail: showDay ? _times(shifts[i]) : null,
              hours: fmtHours(shiftHours(shifts[i], rounding, now: now)),
              onTap: () => onTap(shifts[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShiftRow extends StatefulWidget {
  static const double _minHeight = 60;

  final String title;
  final String? detail;
  final String hours;
  final VoidCallback onTap;

  const _ShiftRow({
    required this.title,
    required this.detail,
    required this.hours,
    required this.onTap,
  });

  @override
  State<_ShiftRow> createState() => _ShiftRowState();
}

class _ShiftRowState extends State<_ShiftRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final detail = widget.detail;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: ColoredBox(
          color: _pressed ? colors.fill : colors.card,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _ShiftRow._minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.label,
                            fontSize: 17,
                            fontFeatures: tabularFigures,
                          ),
                        ),
                        if (detail != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 15,
                              fontFeatures: tabularFigures,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${widget.hours} h',
                    style: TextStyle(
                      color: colors.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: colors.tertiaryLabel,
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
