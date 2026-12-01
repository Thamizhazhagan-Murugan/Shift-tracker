import 'package:flutter_test/flutter_test.dart';
import 'package:shift_tracker/models/shift.dart';
import 'package:shift_tracker/utils/punch.dart';

void main() {
  final morning = DateTime(2026, 12, 1, 7, 0);
  final afternoon = DateTime(2026, 12, 1, 15, 30);

  group('punchIn', () {
    test('adds an in-progress shift and leaves the original list alone', () {
      final before = <Shift>[];

      final after = punchIn(before, morning);

      expect(before, isEmpty);
      expect(after, hasLength(1));
      expect(after.single.start, morning);
      expect(after.single.inProgress, isTrue);
    });
  });

  group('punchOut', () {
    test('ends the in-progress shift without mutating it', () {
      final open = Shift(id: 'a', start: morning);

      final after = punchOut([open], afternoon);

      expect(after.single.end, afternoon);
      expect(open.end, isNull);
    });

    test('leaves finished shifts untouched', () {
      final done = Shift(id: 'a', start: morning, end: afternoon);

      final after = punchOut([done], DateTime(2026, 12, 1, 18));

      expect(after.single.end, afternoon);
    });
  });

  group('activeShift', () {
    test('returns null when every shift is finished', () {
      final done = Shift(id: 'a', start: morning, end: afternoon);

      expect(activeShift([done]), isNull);
    });

    test('returns the shift that is still in progress', () {
      final done = Shift(id: 'a', start: morning, end: afternoon);
      final open = Shift(id: 'b', start: afternoon);

      expect(activeShift([done, open])?.id, 'b');
    });
  });

  group('undo', () {
    test('removeShift undoes a punch-in', () {
      final after = punchIn(const [], morning);

      final undone = removeShift(after, after.single.id);

      expect(undone, isEmpty);
    });

    test('reopenShift undoes a punch-out and keeps the note', () {
      final open = Shift(id: 'a', start: morning, note: 'Line 2');
      final closed = punchOut([open], afternoon);

      final undone = reopenShift(closed, 'a');

      expect(undone.single.inProgress, isTrue);
      expect(undone.single.start, morning);
      expect(undone.single.note, 'Line 2');
    });
  });

  group('replaceShift', () {
    test('swaps only the shift with the matching id', () {
      final a = Shift(id: 'a', start: morning, end: afternoon);
      final b = Shift(id: 'b', start: afternoon);
      final edited = a.copyWith(note: 'Edited');

      final after = replaceShift([a, b], edited);

      expect(after.first.note, 'Edited');
      expect(after.last.id, 'b');
      expect(a.note, '');
    });
  });

  group('shiftsStartingIn', () {
    test('keeps shifts inside the range, newest first', () {
      final early = Shift(id: 'a', start: DateTime(2026, 11, 20, 7));
      final first = Shift(id: 'b', start: DateTime(2026, 11, 22, 7));
      final last = Shift(id: 'c', start: DateTime(2026, 12, 5, 7));
      final afterRange = Shift(id: 'd', start: DateTime(2026, 12, 6, 7));

      final inRange = shiftsStartingIn(
        [early, first, last, afterRange],
        DateTime(2026, 11, 22),
        DateTime(2026, 12, 6),
      );

      expect(inRange.map((s) => s.id), ['c', 'b']);
    });
  });
}
