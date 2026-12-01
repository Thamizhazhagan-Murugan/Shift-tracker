import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// One part of the launch animation: [child] fades in and rises into place
/// during its own slice of the shared [animation].
///
/// The slices overlap, so the screen reads as one wave: the most important
/// part starts first and travels furthest, and what follows moves less.
class Entrance extends StatelessWidget {
  final Animation<double> animation;

  /// When this part starts and how long it takes, on the launch timeline.
  final Duration start;
  final Duration length;

  /// How far below its resting place the part starts, in logical pixels.
  final double rise;

  /// Scale the part starts at. 1 means no scaling.
  final double scaleFrom;

  /// Set to false for parts that must not be faded with an opacity widget,
  /// such as glass, which fades itself.
  final bool fade;
  final Curve curve;
  final Widget child;

  const Entrance({
    super.key,
    required this.animation,
    required this.start,
    required this.length,
    required this.child,
    this.rise = 0,
    this.scaleFrom = 1,
    this.fade = true,
    this.curve = AppMotion.easeOut,
  });

  /// Progress of this part from 0 to 1 at the animation's current value.
  static double progress(
    Animation<double> animation,
    Duration start,
    Duration length, [
    Curve curve = AppMotion.easeOut,
  ]) {
    final total = AppMotion.launch.inMilliseconds;
    final begin = start.inMilliseconds / total;
    final end = (start.inMilliseconds + length.inMilliseconds) / total;
    return Interval(begin, end.clamp(0.0, 1.0).toDouble(), curve: curve)
        .transform(animation.value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, inner) {
        final t = progress(animation, start, length, curve);
        return Opacity(
          opacity: fade ? t : 1,
          child: Transform.translate(
            offset: Offset(0, rise * (1 - t)),
            child: Transform.scale(
              scale: scaleFrom + (1 - scaleFrom) * t,
              child: inner,
            ),
          ),
        );
      },
    );
  }
}
