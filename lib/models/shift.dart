/// A single work shift: a punch-in, an optional punch-out, and a note.
class Shift {
  final String id;
  DateTime start;
  DateTime? end; // null while the shift is still in progress
  String note;

  Shift({
    required this.id,
    required this.start,
    this.end,
    this.note = '',
  });

  bool get inProgress => end == null;

  /// A copy with the given fields replaced. [end] can only be set here, not
  /// cleared; use [reopened] to clear it.
  Shift copyWith({DateTime? start, DateTime? end, String? note}) => Shift(
        id: id,
        start: start ?? this.start,
        end: end ?? this.end,
        note: note ?? this.note,
      );

  /// A copy that is in progress again (no punch-out time).
  Shift reopened() => Shift(id: id, start: start, note: note);

  Map<String, dynamic> toJson() => {
        'id': id,
        'start': start.toIso8601String(),
        'end': end?.toIso8601String(),
        'note': note,
      };

  factory Shift.fromJson(Map<String, dynamic> json) => Shift(
        id: json['id'] as String,
        start: DateTime.parse(json['start'] as String),
        end: json['end'] == null ? null : DateTime.parse(json['end'] as String),
        note: (json['note'] as String?) ?? '',
      );
}
