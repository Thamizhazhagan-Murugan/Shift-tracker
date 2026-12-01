import 'package:flutter/cupertino.dart';

// Layout sizes shared across screens.
const double pagePadding = 16;
const double cardRadius = 20;
const double minTouchTarget = 44;
const double punchButtonHeight = 60;
const double hairlineWidth = 0.5;

/// Shared motion values, so every animation in the app feels related.
/// Things that enter or leave use [easeOut]; things that move across the
/// screen use [easeInOut]. Exits are shorter than entrances.
class AppMotion {
  static const Cubic easeOut = Cubic(0.23, 1, 0.32, 1);
  static const Cubic easeInOut = Cubic(0.77, 0, 0.175, 1);

  /// The curve of an iOS sheet or pushed screen: quick start, long settle.
  static const Cubic easeDrawer = Cubic(0.32, 0.72, 0, 1);

  static const Duration quick = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration exit = Duration(milliseconds: 140);
  static const Duration move = Duration(milliseconds: 300);
  static const Duration slide = Duration(milliseconds: 380);

  /// Length of the whole launch animation; its parts overlap inside it.
  static const Duration launch = Duration(milliseconds: 900);

  /// How far content slides when it changes, in logical pixels.
  static const double shift = 16;
}

/// Keeps digits the same width so running numbers do not jitter.
const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

/// Apple system colors resolved for the current light or dark appearance.
class AppColors {
  /// Fixed fills for the punch button. White text on either passes 4.5:1.
  static const Color punchIn = Color(0xFF1F7A37);
  static const Color punchOut = Color(0xFFD70015);
  static const Color onPunch = CupertinoColors.white;

  final Color background;
  final Color card;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;
  final Color separator;
  final Color fill;
  final Color accent;
  final Color accentSoft;
  final Color clockedIn;
  final Color destructive;

  const AppColors._({
    required this.background,
    required this.card,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.separator,
    required this.fill,
    required this.accent,
    required this.accentSoft,
    required this.clockedIn,
    required this.destructive,
  });

  factory AppColors.of(BuildContext context) {
    Color resolve(CupertinoDynamicColor color) => color.resolveFrom(context);
    final accent = resolve(CupertinoColors.systemBlue);
    return AppColors._(
      background: resolve(CupertinoColors.systemGroupedBackground),
      card: resolve(CupertinoColors.secondarySystemGroupedBackground),
      label: resolve(CupertinoColors.label),
      secondaryLabel: resolve(CupertinoColors.secondaryLabel),
      tertiaryLabel: resolve(CupertinoColors.tertiaryLabel),
      separator: resolve(CupertinoColors.separator),
      fill: resolve(CupertinoColors.tertiarySystemFill),
      accent: accent,
      accentSoft: accent.withValues(alpha: 0.4),
      clockedIn: resolve(CupertinoColors.systemGreen),
      destructive: resolve(CupertinoColors.systemRed),
    );
  }
}
