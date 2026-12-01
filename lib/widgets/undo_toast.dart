import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// A short message that floats above the tab bar, with an optional Undo.
class UndoToast extends StatelessWidget {
  final String message;
  final VoidCallback? onUndo;

  const UndoToast({super.key, required this.message, this.onUndo});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.toast,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: AppColors.onToast,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
                if (onUndo != null)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minSize: minTouchTarget,
                    onPressed: onUndo,
                    child: const Text(
                      'Undo',
                      style: TextStyle(
                        color: AppColors.toastAction,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
