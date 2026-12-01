import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/trends.dart';

/// A bar per bucket. Tap a bar to select it; the selected bar takes the
/// accent color.
class HoursBarChart extends StatelessWidget {
  static const double _barArea = 190;
  static const double _labelHeight = 16;
  static const double _labelGap = 6;
  static const double _minBar = 3;

  /// Above this many bars, only every second label is drawn so they fit.
  static const int _denseCount = 10;

  final List<TrendBucket> buckets;
  final int selected;
  final void Function(int index) onSelect;

  const HoursBarChart({
    super.key,
    required this.buckets,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final maxHours =
        buckets.fold<double>(0, (max, b) => math.max(max, b.hours));
    final dense = buckets.length > _denseCount;
    return SizedBox(
      height: _barArea + _labelGap + _labelHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < buckets.length; i++)
            Expanded(
              child: _Bar(
                bucket: buckets[i],
                height: maxHours <= 0
                    ? _minBar
                    : math.max(_minBar, _barArea * buckets[i].hours / maxHours),
                selected: i == selected,
                showLabel: !dense || (buckets.length - 1 - i).isEven,
                gap: dense ? 2 : 5,
                colors: colors,
                onTap: () => onSelect(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final TrendBucket bucket;
  final double height;
  final bool selected;
  final bool showLabel;
  final double gap;
  final AppColors colors;
  final VoidCallback onTap;

  const _Bar({
    required this.bucket,
    required this.height,
    required this.selected,
    required this.showLabel,
    required this.gap,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${bucket.fullLabel}, ${fmtHours(bucket.hours)} hours',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: gap),
              // Bars grow or shrink to their new height when the data or
              // the Day / Week / Month mode changes.
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppMotion.move,
                curve: AppMotion.easeOut,
                height: height,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: selected ? colors.accent : colors.accentSoft,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(5),
                    bottom: Radius.circular(2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: HoursBarChart._labelGap),
            SizedBox(
              height: HoursBarChart._labelHeight,
              // An empty label must not reach FittedBox, which cannot scale
              // a zero-width child.
              child: showLabel
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        bucket.label,
                        maxLines: 1,
                        style: TextStyle(
                          color:
                              selected ? colors.label : colors.secondaryLabel,
                          fontSize: 12,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
