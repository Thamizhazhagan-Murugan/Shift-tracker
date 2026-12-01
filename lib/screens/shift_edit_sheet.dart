import 'package:flutter/cupertino.dart';

import '../models/shift.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/group_card.dart';
import '../widgets/sheet_scaffold.dart';

/// Result returned from the edit sheet.
class ShiftEditResult {
  final DateTime start;
  final DateTime? end;
  final String note;
  final bool deleted;

  const ShiftEditResult({
    required this.start,
    required this.end,
    required this.note,
    this.deleted = false,
  });

  factory ShiftEditResult.delete() => ShiftEditResult(
      start: DateTime.now(), end: null, note: '', deleted: true);
}

enum _Field { none, start, end }

/// Bottom sheet to add or edit a shift.
class ShiftEditSheet extends StatefulWidget {
  static const int maxNoteLength = 120;
  static const Duration defaultLength = Duration(hours: 8);
  static const int defaultStartHour = 9;

  final Shift? shift; // null = adding a new shift
  final DateTime? initialDay; // default day for a new shift (from calendar)

  const ShiftEditSheet({super.key, this.shift, this.initialDay});

  @override
  State<ShiftEditSheet> createState() => _ShiftEditSheetState();
}

class _ShiftEditSheetState extends State<ShiftEditSheet> {
  static const double _pickerHeight = 200;

  late DateTime _start;
  DateTime? _end;

  /// Where the punch-out picker opens for a shift that is still running.
  /// The shift only ends once the user actually picks a time.
  late final DateTime _draftEnd;
  late final TextEditingController _note;
  _Field _open = _Field.none;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _draftEnd = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final shift = widget.shift;
    if (shift != null) {
      _start = shift.start;
      _end = shift.end;
      _note = TextEditingController(text: shift.note);
      return;
    }
    final day = widget.initialDay;
    _start = day == null
        ? DateTime(now.year, now.month, now.day, now.hour)
        : DateTime(day.year, day.month, day.day,
            ShiftEditSheet.defaultStartHour);
    _end = _start.add(ShiftEditSheet.defaultLength);
    _note = TextEditingController();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _toggle(_Field field) {
    setState(() {
      _error = null;
      _open = _open == field ? _Field.none : field;
    });
  }

  void _markInProgress() {
    setState(() {
      _end = null;
      _open = _Field.none;
      _error = null;
    });
  }

  void _save() {
    final end = _end;
    if (end != null && !end.isAfter(_start)) {
      setState(() => _error =
          'The punch-out time must be after the punch-in time.');
      return;
    }
    Navigator.pop(
      context,
      ShiftEditResult(start: _start, end: end, note: _note.text.trim()),
    );
  }

  String _format(DateTime d) => '${fmtLongDay(d)}, ${fmtClock(d)}';

  Widget _picker(DateTime value, ValueChanged<DateTime> onChanged) {
    return SizedBox(
      height: _pickerHeight,
      child: CupertinoDatePicker(
        key: ValueKey(_open),
        mode: CupertinoDatePickerMode.dateAndTime,
        initialDateTime: value,
        onDateTimeChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isEditing = widget.shift != null;
    final end = _end;
    final error = _error;
    return SheetScaffold(
      title: isEditing ? 'Edit shift' : 'Add a shift',
      actionLabel: 'Save',
      onAction: _save,
      onCancel: () => Navigator.pop(context),
      children: [
        GroupCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _FieldRow(
                label: 'Punched in',
                value: _format(_start),
                selected: _open == _Field.start,
                onTap: () => _toggle(_Field.start),
              ),
              if (_open == _Field.start)
                _picker(_start, (d) => setState(() => _start = d)),
              const RowDivider(),
              _FieldRow(
                label: 'Punched out',
                value: end == null ? 'Still on the clock' : _format(end),
                selected: _open == _Field.end,
                onTap: () => _toggle(_Field.end),
              ),
              if (_open == _Field.end)
                _picker(end ?? _draftEnd, (d) => setState(() => _end = d)),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
            child: Text(
              error,
              style: TextStyle(color: colors.destructive, fontSize: 15),
            ),
          ),
        const SizedBox(height: 16),
        GroupCard(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: CupertinoTextField(
            controller: _note,
            placeholder: 'Note (optional)',
            maxLength: ShiftEditSheet.maxNoteLength,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: null,
            style: TextStyle(color: colors.label, fontSize: 17),
          ),
        ),
        if (isEditing && end != null)
          CupertinoButton(
            onPressed: _markInProgress,
            child: const Text('Mark as still on the clock'),
          ),
        if (isEditing)
          CupertinoButton(
            onPressed: () =>
                Navigator.pop(context, ShiftEditResult.delete()),
            child: Text(
              'Delete shift',
              style: TextStyle(color: colors.destructive),
            ),
          ),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  static const double _minHeight = 52;

  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _FieldRow({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Text(
                  label,
                  style: TextStyle(color: colors.label, fontSize: 17),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: selected ? colors.accent : colors.secondaryLabel,
                      fontSize: 17,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
