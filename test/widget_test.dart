import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:shift_tracker/main.dart';
import 'package:shift_tracker/models/settings.dart';
import 'package:shift_tracker/services/repository.dart';
import 'package:shift_tracker/widgets/hours_bar_chart.dart';
import 'package:shift_tracker/widgets/month_grid.dart';

Future<Repository> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> saved = const {},
}) async {
  // A phone-sized screen (360 x 800), so the layout matches real use.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(saved);
  final repo = await Repository.open();
  await tester.pumpWidget(ShiftTrackerApp(repository: repo));
  // Let the launch animation finish so every control is in its resting place.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return repo;
}

/// Lets sheet, toast and button animations finish. The first pump starts
/// them; the second moves the clock past their end.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('punch in then punch out records a shift', (tester) async {
    final repo = await _pumpApp(tester);

    expect(find.text('Off the clock'), findsOneWidget);
    expect(find.text('Punch in'), findsOneWidget);

    await tester.tap(find.text('Punch in'));
    await _settle(tester);
    expect(find.textContaining('On the clock since'), findsOneWidget);
    expect(find.text('Punch out'), findsOneWidget);
    expect(repo.loadShifts().single.inProgress, isTrue);

    await tester.tap(find.text('Punch out'));
    await _settle(tester);
    expect(find.text('Off the clock'), findsOneWidget);
    expect(repo.loadShifts().single.inProgress, isFalse);
  });

  testWidgets('undo after punching in removes the shift', (tester) async {
    final repo = await _pumpApp(tester);

    await tester.tap(find.text('Punch in'));
    await _settle(tester);
    expect(find.textContaining('Punched in at'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await _settle(tester);

    expect(find.text('Off the clock'), findsOneWidget);
    expect(repo.loadShifts(), isEmpty);
  });

  testWidgets('undo after punching out reopens the shift', (tester) async {
    final repo = await _pumpApp(tester);
    await tester.tap(find.text('Punch in'));
    await _settle(tester);
    await tester.tap(find.text('Punch out'));
    await _settle(tester);
    expect(find.textContaining('Punched out at'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await _settle(tester);

    expect(find.text('Punch out'), findsOneWidget);
    expect(repo.loadShifts().single.inProgress, isTrue);
  });

  testWidgets('the undo message goes away on its own', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Punch in'));
    await _settle(tester);
    expect(find.text('Undo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);

    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('the pay period shows progress toward the target',
      (tester) async {
    await _pumpApp(tester);

    expect(find.text('This pay period'), findsOneWidget);
    expect(
      find.text('of ${Settings.defaultTargetHours} hours, 80.00 to go'),
      findsOneWidget,
    );
  });

  testWidgets('calendar and trends tabs render', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Calendar').last);
    await _settle(tester);
    expect(find.byType(MonthGrid), findsOneWidget);
    expect(find.text('No shifts on this day.'), findsOneWidget);

    await tester.tap(find.text('Trends').last);
    await _settle(tester);
    expect(find.byType(HoursBarChart), findsOneWidget);
    expect(find.text('Total shown'), findsOneWidget);

    // Every mode lays out without errors, including Day, which hides
    // alternate labels.
    await tester.tap(find.text('Week'));
    await _settle(tester);
    expect(find.text('This week'), findsOneWidget);
    await tester.tap(find.text('Month'));
    await _settle(tester);
    expect(find.text('This month'), findsOneWidget);
  });

  testWidgets('settings can raise the target hours', (tester) async {
    final repo = await _pumpApp(tester);

    await tester.tap(find.byIcon(CupertinoIcons.gear));
    await _settle(tester);
    expect(find.text('Target hours per period'), findsOneWidget);

    await tester.tap(find.byIcon(CupertinoIcons.plus_circle));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await _settle(tester);

    expect(repo.loadSettings().targetHours,
        Settings.defaultTargetHours + Settings.targetStep);
    expect(find.text('of 84 hours, 84.00 to go'), findsOneWidget);
  });

  testWidgets('a shift can be added from the Track tab', (tester) async {
    final repo = await _pumpApp(tester);

    await tester.tap(find.text('Add shift'));
    await _settle(tester);
    expect(find.text('Add a shift'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await _settle(tester);

    expect(repo.loadShifts(), hasLength(1));
    expect(repo.loadShifts().single.inProgress, isFalse);
  });

  testWidgets('opening the punch-out picker does not end a running shift',
      (tester) async {
    final repo = await _pumpApp(tester);
    await tester.tap(find.text('Punch in'));
    await _settle(tester);

    await tester.tap(find.text('Today'));
    await _settle(tester);
    expect(find.text('Edit shift'), findsOneWidget);
    await tester.tap(find.text('Punched out'));
    await _settle(tester);
    await tester.tap(find.text('Punched out'));
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);

    expect(repo.loadShifts().single.inProgress, isTrue);
  });

  testWidgets('a tab keeps its state after switching away and back',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Trends').last);
    await _settle(tester);
    await tester.tap(find.text('Month'));
    await _settle(tester);
    expect(find.text('This month'), findsOneWidget);

    await tester.tap(find.text('Track').last);
    await _settle(tester);
    expect(find.text('This month'), findsNothing);
    expect(find.text('Punch in'), findsOneWidget);

    await tester.tap(find.text('Trends').last);
    await _settle(tester);
    expect(find.text('This month'), findsOneWidget);
  });

  testWidgets('the pay period arrows move to the previous period and back',
      (tester) async {
    await _pumpApp(tester);
    expect(find.text('This pay period'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Previous pay period'));
    await _settle(tester);
    expect(find.text('Pay period'), findsOneWidget);
    expect(find.text('This pay period'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Next pay period'));
    await _settle(tester);
    expect(find.text('This pay period'), findsOneWidget);
  });

  testWidgets('the launch animation ends with everything in place',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final repo = await Repository.open();

    await tester.pumpWidget(ShiftTrackerApp(repository: repo));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // Part-way through, the screen is already usable.
    expect(find.text('Punch in'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Punch in'));
    await _settle(tester);
    expect(repo.loadShifts(), hasLength(1));
  });

  for (final motion in TabMotion.values) {
    testWidgets('tabs switch with the ${motion.label} transition',
        (tester) async {
      final settings = Settings(
        periodStart: DateTime(2026, 11, 22),
        tabMotion: motion,
      );
      await _pumpApp(tester, saved: {
        'shift_tracker.settings.v1': jsonEncode(settings.toJson()),
      });

      await tester.tap(find.text('Trends').last);
      await _settle(tester);
      expect(find.byType(HoursBarChart), findsOneWidget);
      expect(find.text('Punch in'), findsNothing);

      await tester.tap(find.text('Track').last);
      await _settle(tester);
      expect(find.text('Punch in'), findsOneWidget);
      expect(find.byType(HoursBarChart), findsNothing);
    });
  }

  testWidgets('dragging the tab pill to another tab opens it',
      (tester) async {
    await _pumpApp(tester);
    expect(find.text('Punch in'), findsOneWidget);

    // Drag from the Track tab across to the Trends tab.
    await tester.drag(find.text('Track').last, const Offset(210, 0));
    await _settle(tester);

    expect(find.byType(HoursBarChart), findsOneWidget);
    expect(find.text('Punch in'), findsNothing);
  });

  testWidgets('a short drag springs the tab pill back', (tester) async {
    await _pumpApp(tester);

    await tester.drag(find.text('Track').last, const Offset(30, 0));
    await _settle(tester);

    expect(find.text('Punch in'), findsOneWidget);
    expect(find.byType(HoursBarChart), findsNothing);
  });

  testWidgets('the tab transition can be changed in settings', (tester) async {
    final repo = await _pumpApp(tester);
    expect(repo.loadSettings().tabMotion, TabMotion.slide);

    await tester.tap(find.byIcon(CupertinoIcons.gear));
    await _settle(tester);
    await tester.ensureVisible(find.text('Zoom'));
    await tester.pump();
    await tester.tap(find.text('Zoom'));
    await _settle(tester);
    await tester.tap(find.text('Done'));
    await _settle(tester);

    expect(repo.loadSettings().tabMotion, TabMotion.zoom);
  });

  testWidgets('the transition speed can be changed in settings and applies',
      (tester) async {
    final repo = await _pumpApp(tester);
    expect(repo.loadSettings().tabSpeed, TabSpeed.normal);

    await tester.tap(find.byIcon(CupertinoIcons.gear));
    await _settle(tester);
    await tester.ensureVisible(find.text('3x'));
    await tester.pump();
    await tester.tap(find.text('3x'));
    await _settle(tester);
    await tester.tap(find.text('Done'));
    await _settle(tester);

    expect(repo.loadSettings().tabSpeed, TabSpeed.triple);

    // At 3x the 380 ms slide is over within 200 ms.
    await tester.tap(find.text('Trends').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Punch in'), findsNothing);
  });
}
