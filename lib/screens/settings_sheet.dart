import 'package:flutter/cupertino.dart';

import '../models/settings.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_nav_bar.dart';
import '../widgets/group_card.dart';
import '../widgets/sheet_scaffold.dart';

/// Bottom sheet for the pay-period start, the target hours and rounding.
class SettingsSheet extends StatefulWidget {
  final Settings settings;

  const SettingsSheet({super.key, required this.settings});

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  static const double _pickerHeight = 180;

  late DateTime _periodStart;
  late int _rounding;
  late int _target;
  late TabMotion _tabMotion;
  late TabSpeed _tabSpeed;
  bool _pickingDate = false;

  /// False until the user picks a date, so Done never rewrites the saved one.
  bool _dateChanged = false;

  @override
  void initState() {
    super.initState();
    final today = _today();
    final saved = widget.settings.periodStart;
    // The picker cannot open on a date after its latest allowed date.
    _periodStart = saved.isAfter(today) ? today : saved;
    _rounding = widget.settings.roundingMinutes;
    _target = widget.settings.targetHours;
    _tabMotion = widget.settings.tabMotion;
    _tabSpeed = widget.settings.tabSpeed;
  }

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void _changeTarget(int delta) {
    setState(() => _target = Settings.clampTarget(_target + delta));
  }

  void _save() {
    Navigator.pop(
      context,
      Settings(
        periodStart:
            _dateChanged ? _periodStart : widget.settings.periodStart,
        roundingMinutes: _rounding,
        targetHours: _target,
        tabMotion: _tabMotion,
        tabSpeed: _tabSpeed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final labelStyle = TextStyle(color: colors.label, fontSize: 17);
    final hintStyle = TextStyle(color: colors.secondaryLabel, fontSize: 13);
    return SheetScaffold(
      title: 'Settings',
      actionLabel: 'Done',
      onAction: _save,
      onCancel: () => Navigator.pop(context),
      children: [
        GroupCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _pickingDate = !_pickingDate),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Pay period starts', style: labelStyle),
                        ),
                        Text(
                          '${fmtLongDay(_periodStart)}, ${_periodStart.year}',
                          style: TextStyle(
                            color: _pickingDate
                                ? colors.accent
                                : colors.secondaryLabel,
                            fontSize: 17,
                            fontFeatures: tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_pickingDate)
                SizedBox(
                  height: _pickerHeight,
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: _periodStart,
                    maximumDate: _today(),
                    onDateTimeChanged: (d) => setState(() {
                      _periodStart = DateTime(d.year, d.month, d.day);
                      _dateChanged = true;
                    }),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 20),
          child: Text(
            'Pick the first day of any real pay period. Periods repeat '
            'every 14 days from that date.',
            style: hintStyle,
          ),
        ),
        GroupCard(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(
            children: [
              Expanded(
                child: Text('Target hours per period', style: labelStyle),
              ),
              IconAction(
                icon: CupertinoIcons.minus_circle,
                label: 'Lower the target by ${Settings.targetStep} hours',
                onPressed: _target > Settings.minTargetHours
                    ? () => _changeTarget(-Settings.targetStep)
                    : null,
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '$_target',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.label,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ),
              IconAction(
                icon: CupertinoIcons.plus_circle,
                label: 'Raise the target by ${Settings.targetStep} hours',
                onPressed: _target < Settings.maxTargetHours
                    ? () => _changeTarget(Settings.targetStep)
                    : null,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 20),
          child: Text(
            'Sets the progress bar on the Track tab.',
            style: hintStyle,
          ),
        ),
        GroupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Round each shift to the nearest', style: labelStyle),
              const SizedBox(height: 12),
              CupertinoSlidingSegmentedControl<int>(
                groupValue: _rounding,
                onValueChanged: (int? value) {
                  if (value != null) setState(() => _rounding = value);
                },
                children: const {
                  1: _RoundingLabel('Off'),
                  5: _RoundingLabel('5 min'),
                  6: _RoundingLabel('6 min'),
                  15: _RoundingLabel('15 min'),
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        GroupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tab transition', style: labelStyle),
              const SizedBox(height: 12),
              CupertinoSlidingSegmentedControl<TabMotion>(
                groupValue: _tabMotion,
                onValueChanged: (TabMotion? value) {
                  if (value != null) setState(() => _tabMotion = value);
                },
                children: {
                  for (final motion in TabMotion.values)
                    motion: _RoundingLabel(motion.label),
                },
              ),
              const SizedBox(height: 20),
              Text('Transition speed', style: labelStyle),
              const SizedBox(height: 12),
              CupertinoSlidingSegmentedControl<TabSpeed>(
                groupValue: _tabSpeed,
                onValueChanged: (TabSpeed? value) {
                  if (value != null) setState(() => _tabSpeed = value);
                },
                children: {
                  for (final speed in TabSpeed.values)
                    speed: _RoundingLabel(speed.label),
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
          child: Text(
            'How the screen moves when you switch between Track, Calendar '
            'and Trends, and how fast. 2x is twice as fast as 1x.',
            style: hintStyle,
          ),
        ),
      ],
    );
  }
}

/// Text for one segment of a segmented control.
class _RoundingLabel extends StatelessWidget {
  final String text;

  const _RoundingLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text),
    );
  }
}
