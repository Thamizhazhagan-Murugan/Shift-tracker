import 'package:flutter/cupertino.dart';

/// Wraps [child] so it shrinks slightly the moment a finger lands on it.
/// Feedback is on press, not on release, so taps feel immediate.
class Pressable extends StatefulWidget {
  static const double _pressedScale = 0.97;
  static const Duration _duration = Duration(milliseconds: 120);

  final VoidCallback? onPressed;
  final Widget child;

  const Pressable({super.key, required this.onPressed, required this.child});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Pressable._duration;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _pressed ? Pressable._pressedScale : 1,
          duration: duration,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
