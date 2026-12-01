import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// Large-title navigation bar that collapses as the page scrolls. It is clear
/// at the top of the page and gains a near-solid background once content
/// scrolls under it.
///
/// It does not blur what is behind it. A blur here would make the phone copy
/// the whole screen a second time on every frame, on top of the copy the
/// Liquid Glass layer already makes, and that cost shows up as rough scrolling.
class AppNavBar extends StatelessWidget {
  static const double _backgroundOpacity = 0.94;

  final String title;
  final Widget? trailing;

  const AppNavBar({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final opaque = MediaQuery.highContrastOf(context);
    return CupertinoSliverNavigationBar(
      largeTitle: Text(title),
      trailing: trailing,
      transitionBetweenRoutes: false,
      enableBackgroundFilterBlur: false,
      border: null,
      backgroundColor: opaque
          ? colors.background
          : colors.background.withValues(alpha: _backgroundOpacity),
    );
  }
}

/// A round icon button sized to the minimum touch target.
class IconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const IconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(minTouchTarget),
      onPressed: onPressed,
      child: Icon(icon, size: 24, semanticLabel: label),
    );
  }
}
