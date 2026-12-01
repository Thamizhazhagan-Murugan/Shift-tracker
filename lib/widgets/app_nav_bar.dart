import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// Large-title navigation bar that collapses as the page scrolls. Its
/// translucent background lets content blur beneath it.
class AppNavBar extends StatelessWidget {
  static const double _backgroundOpacity = 0.88;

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
