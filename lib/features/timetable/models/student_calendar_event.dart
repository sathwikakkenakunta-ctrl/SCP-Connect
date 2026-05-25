import 'dart:convert';

class StudentCalendarEvent {
  const StudentCalendarEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.dateTime,
    required this.notes,
    this.reminderEnabled = true,
  });

  final String id;
  final String title;
  final String category;
  final DateTime dateTime;
  final String notes;
  final bool reminderEnabled;

  StudentCalendarEvent copyWith({
    String? id,
    String? title,
    String? category,
    DateTime? dateTime,
    String? notes,
    bool? reminderEnabled,
  }) {
    return StudentCalendarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      dateTime: dateTime ?? this.dateTime,
      notes: notes ?? this.notes,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'dateTime': dateTime.toIso8601String(),
      'notes': notes,
      'reminderEnabled': reminderEnabled,
    };
  }

  factory StudentCalendarEvent.fromMap(Map<String, dynamic> map) {
    return StudentCalendarEvent(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      category: (map['category'] ?? 'Reminder').toString(),
      dateTime:
          DateTime.tryParse((map['dateTime'] ?? '').toString()) ??
          DateTime.now(),
      notes: (map['notes'] ?? '').toString(),
      reminderEnabled: map['reminderEnabled'] is bool
          ? map['reminderEnabled'] as bool
          : true,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory StudentCalendarEvent.fromJson(String source) {
    return StudentCalendarEvent.fromMap(
      Map<String, dynamic>.from(jsonDecode(source) as Map),
    );
  }
}
