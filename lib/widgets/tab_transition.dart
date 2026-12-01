import 'package:flutter/cupertino.dart';

import '../models/settings.dart';
import '../theme/app_theme.dart';

enum _Role { incoming, outgoing, hidden }

/// How one tab is drawn at one moment of a transition.
class _Pose {
  final double opacity;

  /// Sideways offset as a fraction of the tab's width.
  final double dx;
  final double scale;

  const _Pose({this.opacity = 1, this.dx = 0, this.scale = 1});

  static const _Pose rest = _Pose();
}

/// Shows one tab at a time and keeps the others alive off screen. Switching
/// animates in the [style] the user picked in Settings:
///
/// - slide: the new tab pushes in from the side that was tapped while the old
///   one slides away and dims
/// - zoom: the new tab grows into place while the old one fades back
/// - fade: a quick crossfade with a very short slide
///
/// With Reduce Motion on, every style becomes a plain crossfade.
class TabTransition extends StatefulWidget {
  final int index;

  /// Tabs that have been opened at least once. Others are not built yet.
  final Set<int> opened;
  final TabMotion style;
  final TabSpeed speed;
  final Widget Function(BuildContext context, int index) builder;

  const TabTransition({
    super.key,
    required this.index,
    required this.opened,
    required this.style,
    required this.speed,
    required this.builder,
  });

  @override
  State<TabTransition> createState() => _TabTransitionState();
}

class _TabTransitionState extends State<TabTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: 1,
  )..addStatusListener(_onStatus);

  int? _previous;
  int _direction = 1;

  void _onStatus(AnimationStatus status) {
    // Once the new tab has arrived, the old one goes fully off screen.
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _previous = null);
    }
  }

  Duration get _duration => widget.speed.apply(switch (widget.style) {
        TabMotion.slide => AppMotion.slide,
        TabMotion.zoom => AppMotion.move,
        TabMotion.fade => AppMotion.standard,
      });

  @override
  void didUpdateWidget(TabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _previous = oldWidget.index;
      _direction = widget.index > oldWidget.index ? 1 : -1;
      _controller
        ..duration = _duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _Role _roleOf(int tab) {
    if (tab == widget.index) return _Role.incoming;
    if (tab == _previous) return _Role.outgoing;
    return _Role.hidden;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // The arriving tab is last, so it is drawn above the one that is leaving.
    final tabs = widget.opened.toList()
      ..sort()
      ..remove(widget.index)
      ..add(widget.index);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final tab in tabs)
          _TabLayer(
            key: ValueKey<int>(tab),
            role: _roleOf(tab),
            style: widget.style,
            plainFade: reduceMotion,
            animation: _controller,
            direction: _direction,
            child: Builder(builder: (context) => widget.builder(context, tab)),
          ),
      ],
    );
  }
}

/// One tab's content. The widget structure is the same in every role, so a
/// tab keeps its state when it is hidden and shown again.
class _TabLayer extends StatelessWidget {
  /// The leaving tab is gone by this point of a zoom or fade.
  static const Curve _quickExit = Interval(0, 0.55, curve: AppMotion.easeOut);

  /// How far the leaving tab drifts in a slide, as a share of its width.
  static const double _slideExit = 0.28;

  /// Slide distance of the fade style, as a share of the width (about 16 px).
  static const double _fadeShift = 0.045;
  static const double _zoomFrom = 0.95;
  static const double _zoomTo = 1.03;

  final _Role role;
  final TabMotion style;
  final bool plainFade;
  final Animation<double> animation;
  final int direction;
  final Widget child;

  const _TabLayer({
    super.key,
    required this.role,
    required this.style,
    required this.plainFade,
    required this.animation,
    required this.direction,
    required this.child,
  });

  _Pose _incoming(double value) {
    final t = AppMotion.easeOut.transform(value);
    if (plainFade) return _Pose(opacity: t);
    switch (style) {
      case TabMotion.slide:
        final s = AppMotion.easeDrawer.transform(value);
        return _Pose(dx: direction * (1 - s));
      case TabMotion.zoom:
        return _Pose(opacity: t, scale: _zoomFrom + (1 - _zoomFrom) * t);
      case TabMotion.fade:
        return _Pose(opacity: t, dx: direction * _fadeShift * (1 - t));
    }
  }

  _Pose _outgoing(double value) {
    final t = _quickExit.transform(value);
    if (plainFade) return _Pose(opacity: 1 - t);
    switch (style) {
      case TabMotion.slide:
        final s = AppMotion.easeDrawer.transform(value);
        return _Pose(opacity: 1 - s, dx: -direction * _slideExit * s);
      case TabMotion.zoom:
        return _Pose(opacity: 1 - t, scale: 1 + (_zoomTo - 1) * t);
      case TabMotion.fade:
        return _Pose(opacity: 1 - t, dx: -direction * _fadeShift * t);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Offstage(
      offstage: role == _Role.hidden,
      child: TickerMode(
        enabled: role == _Role.incoming,
        child: IgnorePointer(
          ignoring: role != _Role.incoming,
          child: AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, inner) {
              final pose = switch (role) {
                _Role.incoming => _incoming(animation.value),
                _Role.outgoing => _outgoing(animation.value),
                _Role.hidden => _Pose.rest,
              };
              return Opacity(
                opacity: pose.opacity.clamp(0.0, 1.0).toDouble(),
                child: FractionalTranslation(
                  translation: Offset(pose.dx, 0),
                  child: Transform.scale(scale: pose.scale, child: inner),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
