import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// A soft halo of light that slowly breathes while [active]: it dims and
/// shrinks, then brightens and swells again. It fades away when not active.
/// Only opacity and scale animate, so it costs almost nothing to run.
class GlowPulse extends StatefulWidget {
  static const Duration _breath = Duration(milliseconds: 1300);
  static const double _dimmest = 0.3;
  static const double _smallest = 0.72;
  static const double _core = 0.9;
  static const double _mid = 0.4;

  final Color color;

  /// Diameter of the whole halo, from one faded edge to the other.
  final double size;
  final bool active;

  const GlowPulse({
    super.key,
    required this.color,
    required this.size,
    required this.active,
  });

  @override
  State<GlowPulse> createState() => _GlowPulseState();
}

class _GlowPulseState extends State<GlowPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: GlowPulse._breath, value: 1);
  late final Animation<double> _fade = Tween<double>(
    begin: GlowPulse._dimmest,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  late final Animation<double> _scale = Tween<double>(
    begin: GlowPulse._smallest,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(GlowPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  /// Breathes only while lit, and holds still when Reduce Motion is on.
  void _sync() {
    final breathe = widget.active && !MediaQuery.disableAnimationsOf(context);
    if (breathe) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      // Hold where it is while fading out, so the light never flashes.
      _controller.stop();
      if (widget.active) _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.standard;
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedOpacity(
          opacity: widget.active ? 1 : 0,
          duration: duration,
          curve: Curves.easeOut,
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: SizedBox.square(
                dimension: widget.size,
                // A gradient gives the soft edge without a blur pass.
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        widget.color.withValues(alpha: GlowPulse._core),
                        widget.color.withValues(alpha: GlowPulse._mid),
                        widget.color.withValues(alpha: 0),
                      ],
                      stops: const [0, 0.45, 1],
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
