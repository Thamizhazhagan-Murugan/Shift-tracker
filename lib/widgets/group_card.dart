import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// A rounded surface on the grouped background, like an inset grouped list.
class GroupCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const GroupCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cardRadius),
        child: ColoredBox(
          color: colors.card,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Hairline between rows inside a [GroupCard], inset to line up with text.
class RowDivider extends StatelessWidget {
  const RowDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: SizedBox(
        height: hairlineWidth,
        width: double.infinity,
        child: ColoredBox(color: colors.separator),
      ),
    );
  }
}

/// Title above a group of content, with an optional action on the right.
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 8, 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minTouchTarget),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: colors.label,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
