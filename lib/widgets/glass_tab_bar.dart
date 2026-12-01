import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/physics.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// One destination in the [GlassTabBar].
class GlassTabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const GlassTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// A floating Liquid Glass capsule holding the tabs. Content scrolls beneath
/// it. Must sit below a [GlassHost].
///
/// Tap a tab, or drag the pill sideways: it follows the finger and springs
/// to the nearest tab on release, carrying the speed of the flick.
class GlassTabBar extends StatefulWidget {
  static const double height = 64;
  static const double maxWidth = 340;
  static const double _inset = 4;
  static const double _pillFill = 0.14;
  static const double _pillGlow = 0.35;
  static const double _liftedScale = 1.07;

  // The spring that settles the pill: quick, with a slight overshoot.
  static const double _response = 0.36;
  static const double _dampingRatio = 0.72;
  static const Tolerance _settled = Tolerance(distance: 0.002, velocity: 0.02);

  /// How far ahead a flick is projected when choosing the tab, in seconds.
  static const double _projection = 0.14;

  /// Past either end the pill follows less and less, like a rubber band.
  static const double _bandPower = 0.7;

  final List<GlassTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// How many times faster than normal the pill settles. 1 is normal.
  final double speed;

  const GlassTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.speed = 1,
  });

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar>
    with SingleTickerProviderStateMixin {
  /// Where the pill is, counted in tabs: 0 is the first tab, 1 the second.
  late final AnimationController _pill = AnimationController.unbounded(
    vsync: this,
    value: widget.currentIndex.toDouble(),
  );
  late int _target = widget.currentIndex;

  bool _dragging = false;

  /// The tab the pill is nearest to while it is being dragged.
  int _nearest = 0;

  /// Where on the pill the finger landed, so the pill does not jump to it.
  double _grab = 0;
  double _downX = 0;

  int get _last => widget.items.length - 1;

  @override
  void didUpdateWidget(GlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The tab was changed from outside this bar; follow it.
    if (!_dragging && widget.currentIndex != _target) {
      _springTo(widget.currentIndex, 0);
    }
  }

  @override
  void dispose() {
    _pill.dispose();
    super.dispose();
  }

  /// Sends the pill to [index] from wherever it is, keeping [velocity]
  /// (in tabs per second) so a flick carries through.
  void _springTo(int index, double velocity) {
    _target = index;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pill.value = index.toDouble();
      return;
    }
    final response = GlassTabBar._response / widget.speed;
    final stiffness = math.pow(2 * math.pi / response, 2);
    final spring = SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: stiffness.toDouble(),
      ratio: GlassTabBar._dampingRatio,
    );
    _pill.animateWith(SpringSimulation(
      spring,
      _pill.value,
      index.toDouble(),
      velocity,
      tolerance: GlassTabBar._settled,
    ));
  }

  double _rubberBand(double x, double max) {
    if (x < 0) return -math.pow(-x, GlassTabBar._bandPower).toDouble();
    if (x > max) {
      return max + math.pow(x - max, GlassTabBar._bandPower).toDouble();
    }
    return x;
  }

  void _select(int index) {
    _springTo(index, 0);
    widget.onTap(index);
  }

  void _dragStart(double slotWidth) {
    final pillLeft = _pill.value * slotWidth;
    final onPill = _downX >= pillLeft && _downX <= pillLeft + slotWidth;
    _grab = onPill ? _downX - pillLeft : slotWidth / 2;
    _pill.stop();
    setState(() {
      _dragging = true;
      _nearest = _pill.value.round().clamp(0, _last).toInt();
    });
  }

  void _dragUpdate(DragUpdateDetails details, double slotWidth) {
    if (!_dragging) return;
    final left =
        _rubberBand(details.localPosition.dx - _grab, _last * slotWidth);
    _pill.value = left / slotWidth;
    final nearest = _pill.value.round().clamp(0, _last).toInt();
    if (nearest != _nearest) setState(() => _nearest = nearest);
  }

  void _dragEnd(double pixelsPerSecond, double slotWidth) {
    if (!_dragging) return;
    final velocity = pixelsPerSecond / slotWidth;
    // Aim for where the flick is heading, not where the finger stopped.
    final projected = _pill.value + velocity * GlassTabBar._projection;
    final index = projected.round().clamp(0, _last).toInt();
    setState(() => _dragging = false);
    _springTo(index, velocity);
    if (index != widget.currentIndex) widget.onTap(index);
  }

  void _dragCancel() {
    if (!_dragging) return;
    setState(() => _dragging = false);
    _springTo(widget.currentIndex, 0);
  }

  @override
  Widget build(BuildContext context) {
    final shown = _dragging ? _nearest : widget.currentIndex;
    return GlassSurface(
      radius: GlassTabBar.height / 2,
      shadow: true,
      child: SizedBox(
        height: GlassTabBar.height,
        child: Padding(
          padding: const EdgeInsets.all(GlassTabBar._inset),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slotWidth = constraints.maxWidth / widget.items.length;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragDown: (details) =>
                    _downX = details.localPosition.dx,
                onHorizontalDragStart: (_) => _dragStart(slotWidth),
                onHorizontalDragUpdate: (details) =>
                    _dragUpdate(details, slotWidth),
                onHorizontalDragEnd: (details) =>
                    _dragEnd(details.primaryVelocity ?? 0, slotWidth),
                onHorizontalDragCancel: _dragCancel,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // One pill moves to the selected tab, so the eye can
                    // follow where the selection went. Only its transform
                    // changes while it moves.
                    AnimatedBuilder(
                      animation: _pill,
                      builder: (context, pill) => Transform.translate(
                        offset: Offset(_pill.value * slotWidth, 0),
                        child: pill,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: slotWidth,
                          height: double.infinity,
                          child: _Pill(lifted: _dragging),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < widget.items.length; i++)
                          Expanded(
                            child: _TabButton(
                              item: widget.items[i],
                              selected: i == shown,
                              onTap: () => _select(i),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The highlight behind the selected tab. It carries a soft accent glow and
/// grows slightly while a finger is holding it.
class _Pill extends StatelessWidget {
  final bool lifted;

  const _Pill({required this.lifted});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.quick;
    return AnimatedScale(
      scale: lifted ? GlassTabBar._liftedScale : 1,
      duration: duration,
      curve: AppMotion.easeOut,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.accent.withValues(alpha: GlassTabBar._pillFill),
          borderRadius: BorderRadius.circular(GlassTabBar.height / 2),
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: GlassTabBar._pillGlow),
              blurRadius: 14,
            ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final GlassTabItem item;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = selected ? colors.accent : colors.label;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.standard;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // The color eases to its new value while the pill moves over.
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: color),
          duration: duration,
          curve: Curves.ease,
          builder: (context, eased, _) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? item.activeIcon : item.icon,
                size: 24,
                color: eased ?? color,
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                style: TextStyle(
                  color: eased ?? color,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
