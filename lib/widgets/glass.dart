import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme/app_theme.dart';

/// Soft shadow that lifts floating glass off the content beneath it.
const List<BoxShadow> glassShadows = [
  BoxShadow(color: Color(0x1F000000), blurRadius: 24, offset: Offset(0, 8)),
];

/// Hosts every glass control on screen in one layer, so the content behind
/// them is sampled once per frame instead of once per control.
///
/// Put this above the content in a [Stack]; glass refracts whatever was
/// painted before it.
class GlassHost extends StatelessWidget {
  final Widget child;

  const GlassHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.brightnessOf(context);
    return LiquidGlassLayer(
      settings: LiquidGlassSettings.ios27Regular(brightness: brightness),
      defaultAppearance:
          LiquidGlassAppearance.ios27Regular(brightness: brightness),
      child: child,
    );
  }
}

/// One Liquid Glass control: it bends and blurs the content behind it, glows
/// under a finger and stretches slightly when pressed. Must sit below a
/// [GlassHost].
///
/// With Increase Contrast on, it becomes a solid bordered surface, and with
/// Reduce Motion on, it does not stretch.
class GlassSurface extends StatelessWidget {
  static const Color _glow = Color(0x29FFFFFF);

  /// Corner radius. Half the height gives a capsule or a circle.
  final double radius;

  /// Draws a soft shadow under the glass. Each shadow costs extra work per
  /// frame, so only the largest control uses one.
  final bool shadow;
  final Widget child;

  const GlassSurface({
    super.key,
    required this.radius,
    required this.child,
    this.shadow = false,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.highContrastOf(context)) {
      final colors = AppColors.of(context);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: colors.secondaryLabel),
        ),
        child: child,
      );
    }
    final glass = LiquidGlass(
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      shadows: shadow ? glassShadows : const [],
      child: GlassGlow(glowColor: _glow, child: child),
    );
    if (MediaQuery.disableAnimationsOf(context)) return glass;
    return LiquidStretch(child: glass);
  }
}

/// A round glass button for a toolbar action.
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const GlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GlassSurface(
      radius: minTouchTarget / 2,
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox.square(
            dimension: minTouchTarget,
            child: Icon(icon, size: 24, color: colors.label),
          ),
        ),
      ),
    );
  }
}
