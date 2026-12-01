import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shift_tracker/utils/format.dart';
import 'package:shift_tracker/utils/trends.dart';
import 'package:shift_tracker/widgets/hours_bar_chart.dart';

const List<TrendBucket> _buckets = [
  TrendBucket(label: '1', fullLabel: 'Day one', hours: 1),
  TrendBucket(label: '2', fullLabel: 'Day two', hours: 2),
  TrendBucket(label: '3', fullLabel: 'Day three', hours: 3),
  TrendBucket(label: '4', fullLabel: 'Day four', hours: 4),
];

/// Pumps a 400-wide chart, so each of the four bars is 100 wide, and
/// returns the list that records every bar the chart selects.
Future<List<int>> _pumpChart(WidgetTester tester) async {
  final picks = <int>[];
  var selected = _buckets.length - 1;
  await tester.pumpWidget(
    CupertinoApp(
      home: Center(
        child: SizedBox(
          width: 400,
          child: StatefulBuilder(
            builder: (context, setState) => HoursBarChart(
              buckets: _buckets,
              selected: selected,
              onSelect: (index) {
                picks.add(index);
                setState(() => selected = index);
              },
            ),
          ),
        ),
      ),
    ),
  );
  return picks;
}

void main() {
  testWidgets('dragging across the chart selects each bar it passes',
      (tester) async {
    // Arrange
    final picks = await _pumpChart(tester);
    final origin = tester.getTopLeft(find.byType(HoursBarChart));

    // Act: press the last bar and drag to the first, one bar at a time.
    final gesture = await tester.startGesture(origin + const Offset(350, 120));
    for (final x in [320.0, 250.0, 150.0, 50.0]) {
      await gesture.moveTo(origin + Offset(x, 120));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));

    // Assert
    expect(picks, [2, 1, 0]);
    expect(find.text('${fmtHours(1)} h'), findsOneWidget);

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('tapping a bar selects it', (tester) async {
    // Arrange
    final picks = await _pumpChart(tester);
    final origin = tester.getTopLeft(find.byType(HoursBarChart));

    // Act
    await tester.tapAt(origin + const Offset(150, 120));
    await tester.pump(const Duration(milliseconds: 300));

    // Assert
    expect(picks, [1]);
  });
}
