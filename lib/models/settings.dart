/// User preferences: the biweekly pay-period anchor, time rounding and the
/// hours the user aims to work in each pay period.
class Settings {
  static const int defaultTargetHours = 80;
  static const int minTargetHours = 8;
  static const int maxTargetHours = 160;
  static const int targetStep = 4;

  /// Local date (time component ignored) that anchors the 14-day pay periods.
  final DateTime periodStart;

  /// Round each shift's duration to the nearest N minutes (1 = no rounding).
  final int roundingMinutes;

  /// Hours the user aims to work in one pay period.
  final int targetHours;

  const Settings({
    required this.periodStart,
    this.roundingMinutes = 1,
    this.targetHours = defaultTargetHours,
  });

  Settings copyWith({
    DateTime? periodStart,
    int? roundingMinutes,
    int? targetHours,
  }) =>
      Settings(
        periodStart: periodStart ?? this.periodStart,
        roundingMinutes: roundingMinutes ?? this.roundingMinutes,
        targetHours: targetHours ?? this.targetHours,
      );

  Map<String, dynamic> toJson() => {
        'periodStart': periodStart.toIso8601String(),
        'roundingMinutes': roundingMinutes,
        'targetHours': targetHours,
      };

  /// Settings saved before the target existed fall back to the default.
  factory Settings.fromJson(Map<String, dynamic> json) => Settings(
        periodStart: DateTime.parse(json['periodStart'] as String),
        roundingMinutes: (json['roundingMinutes'] as int?) ?? 1,
        targetHours: clampTarget(
            (json['targetHours'] as int?) ?? defaultTargetHours),
      );

  /// Default anchor: the most recent Sunday, so periods start on a Sunday.
  factory Settings.defaults() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sunday = today.subtract(Duration(days: today.weekday % 7));
    return Settings(periodStart: sunday);
  }

  /// Keeps a target inside the range the settings sheet allows.
  static int clampTarget(int hours) {
    if (hours < minTargetHours) return minTargetHours;
    if (hours > maxTargetHours) return maxTargetHours;
    return hours;
  }
}
