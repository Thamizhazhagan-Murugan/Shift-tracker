import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/trends.dart';

/// A bar per bucket. Tap a bar to select it, or press and drag across the
/// chart to scrub: the bar under the finger lifts and glows, the bars next
/// to it rise a little, and a label follows with that bar's hours.
class HoursBarChart extends StatefulWidget {
  static const double _tipSpace = 46;
  static const double _tipWidth = 76;
  static const double _tipHeight = 26;
  static const double _barArea = 190;
  static const double _labelHeight = 16;
  static const double _labelGap = 6;
  static const double _minBar = 3;

  /// Above this many bars, only every second label is drawn so they fit.
  static const int _denseCount = 10;

  /// How quickly the lift falls away from the touched bar. Larger spreads
  /// the wave over more neighbours.
  static const double _waveWidth = 1.6;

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
  State<HoursBarChart> createState() => _HoursBarChartState();
}

class _HoursBarChartState extends State<HoursBarChart> {
  /// True while a finger is down on the chart.
  bool _scrubbing = false;

  /// The bar under a finger that has pressed but not yet tapped or dragged.
  /// It lifts straight away, but is only selected once the gesture is known
  /// not to be a page scroll.
  int? _pressed;

  int _indexAt(double x, double width) {
    final count = widget.buckets.length;
    return (x / (width / count)).floor().clamp(0, count - 1).toInt();
  }

  void _press(double x, double width) {
    if (widget.buckets.isEmpty) return;
    setState(() {
      _scrubbing = true;
      _pressed = _indexAt(x, width);
    });
  }

  void _touch(double x, double width) {
    if (widget.buckets.isEmpty) return;
    final index = _indexAt(x, width);
    if (!_scrubbing || _pressed != null) {
      setState(() {
        _scrubbing = true;
        _pressed = null;
      });
    }
    if (index == widget.selected) return;
    HapticFeedback.selectionClick();
    widget.onSelect(index);
  }

  void _release() {
    if (!_scrubbing && _pressed == null) return;
    setState(() {
      _scrubbing = false;
      _pressed = null;
    });
  }

  /// 1 for the touched bar, falling towards 0 for bars further away.
  double _lift(int index) {
    if (!_scrubbing) return 0;
    final distance = (index - (_pressed ?? widget.selected)).abs();
    return math.exp(-distance * distance / HoursBarChart._waveWidth);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final buckets = widget.buckets;
    final focus = _pressed ?? widget.selected;
    final maxHours =
        buckets.fold<double>(0, (max, b) => math.max(max, b.hours));
    final dense = buckets.length > HoursBarChart._denseCount;
    return SizedBox(
      height: HoursBarChart._tipSpace +
          HoursBarChart._barArea +
          HoursBarChart._labelGap +
          HoursBarChart._labelHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _press(details.localPosition.dx, width),
            onTapUp: (details) {
              _touch(details.localPosition.dx, width);
              _release();
            },
            onTapCancel: _release,
            onHorizontalDragStart: (details) =>
                _touch(details.localPosition.dx, width),
            onHorizontalDragUpdate: (details) =>
                _touch(details.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _release(),
            onHorizontalDragCancel: _release,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < buckets.length; i++)
                        Expanded(
                          child: _Bar(
                            bucket: buckets[i],
                            height: maxHours <= 0
                                ? HoursBarChart._minBar
                                : math.max(
                                    HoursBarChart._minBar,
                                    HoursBarChart._barArea *
                                        buckets[i].hours /
                                        maxHours,
                                  ),
                            selected: i == widget.selected,
                            lift: _lift(i),
                            showLabel:
                                !dense || (buckets.length - 1 - i).isEven,
                            gap: dense ? 2 : 5,
                            colors: colors,
                            onSelect: () => widget.onSelect(i),
                          ),
                        ),
                    ],
                  ),
                ),
                if (focus >= 0 && focus < buckets.length)
                  _Tip(
                    text: '${fmtHours(buckets[focus].hours)} h',
                    center: (focus + 0.5) * width / buckets.length,
                    chartWidth: width,
                    visible: _scrubbing,
                    colors: colors,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The label that follows the touched bar while scrubbing.
class _Tip extends StatelessWidget {
  final String text;

  /// Horizontal centre of the touched bar.
  final double center;
  final double chartWidth;
  final bool visible;
  final AppColors colors;

  const _Tip({
    required this.text,
    required this.center,
    required this.chartWidth,
    required this.visible,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final maxLeft = math.max(0.0, chartWidth - HoursBarChart._tipWidth);
    final left = (center - HoursBarChart._tipWidth / 2).clamp(0.0, maxLeft);
    return Positioned(
      left: 0,
      top: 0,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: left.toDouble()),
            duration: reduceMotion ? Duration.zero : AppMotion.quick,
            curve: AppMotion.easeOut,
            builder: (context, x, tip) => Transform.translate(
              offset: Offset(x, 0),
              child: tip,
            ),
            child: AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: reduceMotion ? Duration.zero : AppMotion.quick,
              curve: Curves.easeOut,
              child: Container(
                width: HoursBarChart._tipWidth,
                height: HoursBarChart._tipHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.label,
                  borderRadius:
                      BorderRadius.circular(HoursBarChart._tipHeight / 2),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      text,
                      maxLines: 1,
                      style: TextStyle(
                        color: colors.card,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  static const double _liftWide = 0.14;
  static const double _liftTall = 0.09;
  static const double _glow = 0.5;

  final TrendBucket bucket;
  final double height;
  final bool selected;

  /// How much this bar reacts to the finger, from 0 (not at all) to 1.
  final double lift;
  final bool showLabel;
  final double gap;
  final AppColors colors;
  final VoidCallback onSelect;

  const _Bar({
    required this.bucket,
    required this.height,
    required this.selected,
    required this.lift,
    required this.showLabel,
    required this.gap,
    required this.colors,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${bucket.fullLabel}, ${fmtHours(bucket.hours)} hours',
      onTap: onSelect,
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gap),
            // The lift is a transform only, so scrubbing never re-lays out
            // the chart. It eases, which lets the wave trail the finger.
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: reduceMotion ? 0 : lift),
              duration: reduceMotion ? Duration.zero : AppMotion.standard,
              curve: AppMotion.easeOut,
              builder: (context, eased, bar) => Transform.scale(
                scaleX: 1 + _liftWide * eased,
                scaleY: 1 + _liftTall * eased,
                alignment: Alignment.bottomCenter,
                child: bar,
              ),
              // Bars grow or shrink to their new height when the data or
              // the Day / Week / Month mode changes.
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : AppMotion.move,
                curve: AppMotion.easeOut,
                height: height,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: selected ? colors.accent : colors.accentSoft,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(5),
                    bottom: Radius.circular(2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.accent
                          .withValues(alpha: selected ? _glow : 0),
                      blurRadius: selected ? 14 : 0,
                    ),
                  ],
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
                        color: selected ? colors.label : colors.secondaryLabel,
                        fontSize: 12,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
