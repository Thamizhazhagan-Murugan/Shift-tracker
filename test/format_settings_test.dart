import 'package:flutter_test/flutter_test.dart';
import 'package:shift_tracker/models/settings.dart';
import 'package:shift_tracker/utils/format.dart';

void main() {
  group('fmtTimer', () {
    test('shows hours, minutes and seconds', () {
      const elapsed = Duration(hours: 2, minutes: 14, seconds: 7);

      expect(fmtTimer(elapsed), '2:14:07');
    });

    test('shows zero for a negative duration', () {
      expect(fmtTimer(const Duration(seconds: -5)), '0:00:00');
    });

    test('keeps counting past ten hours', () {
      expect(fmtTimer(const Duration(hours: 12, seconds: 3)), '12:00:03');
    });
  });

  group('fmtHoursShort', () {
    test('drops the decimal for whole hours', () {
      expect(fmtHoursShort(8), '8');
    });

    test('keeps one decimal otherwise', () {
      expect(fmtHoursShort(8.5), '8.5');
      expect(fmtHoursShort(9.25), '9.3');
    });
  });

  group('month names', () {
    test('formats a month and year', () {
      expect(fmtMonthYear(DateTime(2026, 12, 1)), 'December 2026');
      expect(fmtMonthAbbrev(11), 'Nov');
    });
  });

  group('Settings', () {
    test('round-trips through JSON', () {
      final settings = Settings(
        periodStart: DateTime(2026, 11, 22),
        roundingMinutes: 15,
        targetHours: 72,
      );

      final restored = Settings.fromJson(settings.toJson());

      expect(restored.periodStart, DateTime(2026, 11, 22));
      expect(restored.roundingMinutes, 15);
      expect(restored.targetHours, 72);
    });

    test('uses the default target for settings saved before it existed', () {
      final restored = Settings.fromJson({
        'periodStart': DateTime(2026, 11, 22).toIso8601String(),
        'roundingMinutes': 5,
      });

      expect(restored.targetHours, Settings.defaultTargetHours);
      expect(restored.roundingMinutes, 5);
    });

    test('clamps a stored target that is out of range', () {
      final restored = Settings.fromJson({
        'periodStart': DateTime(2026, 11, 22).toIso8601String(),
        'targetHours': 9999,
      });

      expect(restored.targetHours, Settings.maxTargetHours);
    });

    test('copyWith changes only the given fields', () {
      final settings = Settings(periodStart: DateTime(2026, 11, 22));

      final changed = settings.copyWith(targetHours: 88);

      expect(changed.targetHours, 88);
      expect(changed.periodStart, settings.periodStart);
      expect(changed.roundingMinutes, settings.roundingMinutes);
    });
  });

  group('TabMotion', () {
    test('is saved and restored with the settings', () {
      final settings = Settings(
        periodStart: DateTime(2026, 11, 22),
        tabMotion: TabMotion.zoom,
      );

      final restored = Settings.fromJson(settings.toJson());

      expect(restored.tabMotion, TabMotion.zoom);
    });

    test('defaults to slide for settings saved before it existed', () {
      final restored = Settings.fromJson({
        'periodStart': DateTime(2026, 11, 22).toIso8601String(),
      });

      expect(restored.tabMotion, TabMotion.slide);
    });

    test('falls back to slide for an unknown saved value', () {
      expect(TabMotion.fromName('spin'), TabMotion.slide);
      expect(TabMotion.fromName('fade'), TabMotion.fade);
    });
  });

  group('TabSpeed', () {
    test('is saved and restored with the settings', () {
      final settings = Settings(
        periodStart: DateTime(2026, 11, 22),
        tabSpeed: TabSpeed.triple,
      );

      final restored = Settings.fromJson(settings.toJson());

      expect(restored.tabSpeed, TabSpeed.triple);
    });

    test('defaults to 1x for settings saved before it existed', () {
      final restored = Settings.fromJson({
        'periodStart': DateTime(2026, 11, 22).toIso8601String(),
      });

      expect(restored.tabSpeed, TabSpeed.normal);
      expect(TabSpeed.fromName('warp'), TabSpeed.normal);
    });

    test('2x halves a duration and 0.5x doubles it', () {
      const base = Duration(milliseconds: 380);

      expect(TabSpeed.normal.apply(base), base);
      expect(TabSpeed.twice.apply(base), const Duration(milliseconds: 190));
      expect(TabSpeed.half.apply(base), const Duration(milliseconds: 760));
    });
  });
}
