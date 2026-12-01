import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// Crossfades to new content with a short slide in the direction of travel:
/// when [position] goes up, the new content arrives from the right and the
/// old leaves to the left, and the reverse when it goes down.
///
/// Content that changes while [position] stays the same updates in place,
/// with no animation. With Reduce Motion on, it fades without sliding.
class DirectionalSwitcher extends StatefulWidget {
  /// Where this content sits in its sequence, such as a period or month
  /// number. A change triggers the transition.
  final int position;
  final Widget child;

  const DirectionalSwitcher({
    super.key,
    required this.position,
    required this.child,
  });

  @override
  State<DirectionalSwitcher> createState() => _DirectionalSwitcherState();
}

class _DirectionalSwitcherState extends State<DirectionalSwitcher> {
  int _direction = 1;

  @override
  void didUpdateWidget(DirectionalSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.position != widget.position) {
      _direction = widget.position > oldWidget.position ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shift =
        MediaQuery.disableAnimationsOf(context) ? 0.0 : AppMotion.shift;
    final currentKey = ValueKey<int>(widget.position);
    return AnimatedSwitcher(
      duration: AppMotion.standard,
      reverseDuration: AppMotion.exit,
      switchInCurve: AppMotion.easeOut,
      switchOutCurve: AppMotion.easeOut.flipped,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, if (current != null) current],
      ),
      // Rebuilt for the leaving child too, so it always exits in the latest
      // direction.
      transitionBuilder: (child, animation) {
        final incoming = child.key == currentKey;
        final travel = (incoming ? _direction : -_direction) * shift;
        return FadeTransition(
          opacity: animation,
          child: AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, inner) => Transform.translate(
              offset: Offset(travel * (1 - animation.value), 0),
              child: inner,
            ),
          ),
        );
      },
      child: SizedBox(
        key: currentKey,
        width: double.infinity,
        child: widget.child,
      ),
    );
  }
}
