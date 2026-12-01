import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

enum _Role { incoming, outgoing, hidden }

/// Shows one tab at a time and keeps the others alive off screen. Switching
/// crossfades with a short slide toward the tab that was picked; the old tab
/// leaves faster than the new one arrives.
///
/// With Reduce Motion on, tabs crossfade without sliding.
class TabTransition extends StatefulWidget {
  final int index;

  /// Tabs that have been opened at least once. Others are not built yet.
  final Set<int> opened;
  final Widget Function(BuildContext context, int index) builder;

  const TabTransition({
    super.key,
    required this.index,
    required this.opened,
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

  @override
  void didUpdateWidget(TabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _previous = oldWidget.index;
      _direction = widget.index > oldWidget.index ? 1 : -1;
      _controller.forward(from: 0);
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
    final shift =
        MediaQuery.disableAnimationsOf(context) ? 0.0 : AppMotion.shift;
    final tabs = widget.opened.toList()..sort();
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final tab in tabs)
          _TabLayer(
            key: ValueKey<int>(tab),
            role: _roleOf(tab),
            animation: _controller,
            travel: _direction * shift,
            child: Builder(builder: (context) => widget.builder(context, tab)),
          ),
      ],
    );
  }
}

/// One tab's content. The widget structure is the same in every role, so a
/// tab keeps its state when it is hidden and shown again.
class _TabLayer extends StatelessWidget {
  /// The old tab is gone by this point of the transition.
  static const Curve _exit = Interval(0, 0.55, curve: AppMotion.easeOut);

  final _Role role;
  final Animation<double> animation;
  final double travel;
  final Widget child;

  const _TabLayer({
    super.key,
    required this.role,
    required this.animation,
    required this.travel,
    required this.child,
  });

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
              final double opacity;
              final double dx;
              switch (role) {
                case _Role.incoming:
                  final t = AppMotion.easeOut.transform(animation.value);
                  opacity = t;
                  dx = travel * (1 - t);
                case _Role.outgoing:
                  final t = _exit.transform(animation.value);
                  opacity = 1 - t;
                  dx = -travel * t;
                case _Role.hidden:
                  opacity = 1;
                  dx = 0;
              }
              return Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(dx, 0),
                  child: inner,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
