enum DhikrCategory { waking, morning, evening }

class Dhikr {
  const Dhikr({required this.id, required this.text, required this.evening, required this.note, required this.count});

  final int id;
  final String text;

  /// The wording said in the evening instead, when the source gives one.
  final List<String> evening;
  final String note;
  final int count;

  factory Dhikr.fromJson(Map<String, dynamic> json) => Dhikr(
    id: json['id'] as int,
    text: json['text'] as String,
    evening: List<String>.from(json['evening'] as List),
    note: json['note'] as String,
    count: json['count'] as int,
  );
}
