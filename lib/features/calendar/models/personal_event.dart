import 'dart:convert';

class PersonalEvent {
  const PersonalEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.dateTime,
    required this.notes,
    this.reminderEnabled = true,
    this.userId,
  });

  final String id;
  final String title;
  final String category;
  final DateTime dateTime;
  final String notes;
  final bool reminderEnabled;
  final String? userId;

  PersonalEvent copyWith({
    String? id,
    String? title,
    String? category,
    DateTime? dateTime,
    String? notes,
    bool? reminderEnabled,
    String? userId,
  }) {
    return PersonalEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      dateTime: dateTime ?? this.dateTime,
      notes: notes ?? this.notes,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      userId: userId ?? this.userId,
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
      if (userId != null) 'userId': userId,
    };
  }

  factory PersonalEvent.fromMap(Map<String, dynamic> map) {
    return PersonalEvent(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      category: (map['category'] ?? 'Reminder').toString(),
      dateTime: DateTime.tryParse((map['dateTime'] ?? '').toString()) ?? DateTime.now(),
      notes: (map['notes'] ?? '').toString(),
      reminderEnabled: map['reminderEnabled'] is bool ? map['reminderEnabled'] as bool : true,
      userId: map['userId']?.toString(),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory PersonalEvent.fromJson(String source) {
    return PersonalEvent.fromMap(
      Map<String, dynamic>.from(jsonDecode(source) as Map),
    );
  }
}
