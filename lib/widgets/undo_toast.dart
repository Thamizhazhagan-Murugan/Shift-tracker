import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// A short message on a glass pill that floats above the tab bar, with an
/// optional Undo. Must sit below a [GlassHost].
class UndoToast extends StatelessWidget {
  static const double _minHeight = 52;

  final String message;
  final VoidCallback? onUndo;

  const UndoToast({super.key, required this.message, this.onUndo});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: GlassSurface(
        radius: _minHeight / 2,
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: colors.label,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
                if (onUndo != null)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    minimumSize: const Size.square(minTouchTarget),
                    onPressed: onUndo,
                    child: Text(
                      'Undo',
                      style: TextStyle(
                        color: colors.accent,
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
