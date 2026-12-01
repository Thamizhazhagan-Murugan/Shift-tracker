import 'package:flutter/cupertino.dart';

import '../models/shift.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/trends.dart';
import '../widgets/app_nav_bar.dart';
import '../widgets/group_card.dart';
import '../widgets/hours_bar_chart.dart';

/// Bar-chart trends of hours worked by day, week, or month.
class TrendsTab extends StatefulWidget {
  final List<Shift> shifts;
  final int rounding;

  const TrendsTab({super.key, required this.shifts, required this.rounding});

  @override
  State<TrendsTab> createState() => _TrendsTabState();
}

class _TrendsTabState extends State<TrendsTab> {
  TrendMode _mode = TrendMode.day;

  /// The tapped bar, or null to follow the newest bar.
  int? _selected;

  void _setMode(TrendMode? mode) {
    if (mode == null) return;
    setState(() {
      _mode = mode;
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final buckets =
        trendBuckets(widget.shifts, _mode, widget.rounding, DateTime.now());
    final stats = trendStats(buckets);
    final unit = trendUnit(_mode);
    final picked = _selected ?? buckets.length - 1;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      child: CustomScrollView(
        slivers: [
          const AppNavBar(title: 'Trends'),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 16),
              child: CupertinoSlidingSegmentedControl<TrendMode>(
                groupValue: _mode,
                onValueChanged: _setMode,
                children: const {
                  TrendMode.day: _SegmentLabel('Day'),
                  TrendMode.week: _SegmentLabel('Week'),
                  TrendMode.month: _SegmentLabel('Month'),
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: GroupCard(
              child: Row(
                children: [
                  _Stat(
                    label: _mode == TrendMode.day ? 'Today' : 'This $unit',
                    value: fmtHours(stats.current),
                  ),
                  _Stat(
                    label: 'Average per $unit',
                    value: fmtHours(stats.average),
                  ),
                  _Stat(label: 'Total shown', value: fmtHours(stats.total)),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          SliverToBoxAdapter(
            child: GroupCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    buckets[picked].fullLabel,
                    style: TextStyle(
                      color: colors.secondaryLabel,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    '${fmtHours(buckets[picked].hours)} hours',
                    style: TextStyle(
                      color: colors.label,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                  const SizedBox(height: 16),
                  HoursBarChart(
                    buckets: buckets,
                    selected: picked,
                    onSelect: (index) => setState(() => _selected = index),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tap a bar, or press and drag across the bars.',
                    style: TextStyle(
                      color: colors.secondaryLabel,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: bottomInset + 24)),
        ],
      ),
    );
  }
}

class _SegmentLabel extends StatelessWidget {
  final String text;

  const _SegmentLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: colors.label,
              fontSize: 22,
              fontWeight: FontWeight.w600,
              fontFeatures: tabularFigures,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
