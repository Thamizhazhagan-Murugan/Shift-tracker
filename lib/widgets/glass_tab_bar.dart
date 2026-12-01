import 'package:flutter/cupertino.dart';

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
class GlassTabBar extends StatelessWidget {
  static const double height = 64;
  static const double maxWidth = 340;
  static const double _inset = 4;
  static const double _selectedFill = 0.1;

  final List<GlassTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const GlassTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // -1 is the first tab's slot and 1 the last.
    final slot = items.length < 2
        ? 0.0
        : -1 + 2 * currentIndex / (items.length - 1);
    return GlassSurface(
      radius: height / 2,
      shadow: true,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(_inset),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // One pill slides to the selected tab, so the eye can follow
              // where the selection went.
              AnimatedAlign(
                alignment: Alignment(slot, 0),
                duration: reduceMotion ? Duration.zero : AppMotion.move,
                curve: AppMotion.easeInOut,
                child: FractionallySizedBox(
                  widthFactor: 1 / items.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.label.withValues(alpha: _selectedFill),
                      borderRadius: BorderRadius.circular(height / 2),
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _TabButton(
                        item: items[i],
                        selected: i == currentIndex,
                        onTap: () => onTap(i),
                      ),
                    ),
                ],
              ),
            ],
          ),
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
        // The color eases to its new value while the pill slides over.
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
