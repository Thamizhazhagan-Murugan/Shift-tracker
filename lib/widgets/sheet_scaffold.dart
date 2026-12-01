import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// Shared chrome for bottom sheets: a grabber, a title bar with Cancel on the
/// left and the main action on the right, and scrolling content below.
class SheetScaffold extends StatelessWidget {
  static const double _maxHeightFraction = 0.92;

  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onCancel;
  final List<Widget> children;

  const SheetScaffold({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.onCancel,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: (media.size.height - media.viewInsets.bottom) *
              _maxHeightFraction,
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: ColoredBox(
            color: colors.background,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 36,
                    height: 5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.tertiaryLabel,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  _TitleBar(
                    title: title,
                    actionLabel: actionLabel,
                    onAction: onAction,
                    onCancel: onCancel,
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(top: 8, bottom: 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TitleBar extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onCancel;

  const _TitleBar({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              color: colors.label,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size.square(minTouchTarget),
                onPressed: onCancel,
                child: const Text('Cancel'),
              ),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size.square(minTouchTarget),
                onPressed: onAction,
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
