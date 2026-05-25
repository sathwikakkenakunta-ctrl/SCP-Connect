import 'package:shared_preferences/shared_preferences.dart';

import '../models/student_calendar_event.dart';

class StudentEventStorage {
  static const String _storageKey = 'student_calendar_events_v1';

  Future<List<StudentCalendarEvent>> loadEvents() async {
    final preferences = await SharedPreferences.getInstance();
    final rawEvents = preferences.getStringList(_storageKey) ?? const <String>[];

    final events = <StudentCalendarEvent>[];
    for (final rawEvent in rawEvents) {
      try {
        events.add(StudentCalendarEvent.fromJson(rawEvent));
      } catch (_) {
        continue;
      }
    }

    events.sort((first, second) => first.dateTime.compareTo(second.dateTime));
    return events;
  }

  Future<void> saveEvents(List<StudentCalendarEvent> events) async {
    final preferences = await SharedPreferences.getInstance();
    final sortedEvents = [...events]
      ..sort((first, second) => first.dateTime.compareTo(second.dateTime));

    await preferences.setStringList(
      _storageKey,
      sortedEvents.map((event) => event.toJson()).toList(),
    );
  }
}
