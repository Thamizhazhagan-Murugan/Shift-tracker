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
    return GlassSurface(
      radius: height / 2,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(_inset),
          child: Row(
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
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  static const Duration _selectionChange = Duration(milliseconds: 200);
  static const double _selectedFill = 0.1;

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
        : _selectionChange;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            // The selected tab sits on a soft pill inside the glass.
            color: colors.label.withValues(alpha: selected ? _selectedFill : 0),
            borderRadius: BorderRadius.circular(GlassTabBar.height / 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? item.activeIcon : item.icon,
                size: 24,
                color: color,
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                style: TextStyle(
                  color: color,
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
