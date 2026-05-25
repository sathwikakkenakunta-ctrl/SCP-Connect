class TimetablePeriod {
  const TimetablePeriod({
    required this.subject,
    required this.faculty,
    required this.startTime,
    required this.endTime,
    this.room,
  });

  final String subject;
  final String faculty;
  final String startTime;
  final String endTime;
  final String? room;

  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'faculty': faculty,
      'startTime': startTime,
      'endTime': endTime,
      if (room != null) 'room': room,
    };
  }

  factory TimetablePeriod.fromMap(Map<String, dynamic> map) {
    return TimetablePeriod(
      subject: (map['subject'] ?? '').toString(),
      faculty: (map['faculty'] ?? '').toString(),
      startTime: (map['startTime'] ?? '').toString(),
      endTime: (map['endTime'] ?? '').toString(),
      room: map['room']?.toString(),
    );
  }
}

class TimetableDay {
  const TimetableDay({required this.day, required this.periods});

  final String day;
  final List<TimetablePeriod> periods;

  Map<String, dynamic> toMap() {
    return {'day': day, 'periods': periods.map((p) => p.toMap()).toList()};
  }

  factory TimetableDay.fromMap(Map<String, dynamic> map) {
    final periodsList =
        (map['periods'] as List<dynamic>?)
            ?.map((p) => TimetablePeriod.fromMap(p as Map<String, dynamic>))
            .toList() ??
        [];

    return TimetableDay(
      day: (map['day'] ?? '').toString(),
      periods: periodsList,
    );
  }
}

class AcademicTimetable {
  const AcademicTimetable({required this.week});

  final Map<String, List<TimetablePeriod>> week;

  Map<String, dynamic> toMap() {
    return {
      'week': week.map(
        (day, periods) => MapEntry(day, periods.map((p) => p.toMap()).toList()),
      ),
    };
  }

  factory AcademicTimetable.fromMap(Map<String, dynamic> map) {
    final weekMap = <String, List<TimetablePeriod>>{};

    final weekData = map['week'] as Map<String, dynamic>? ?? map;

    for (final entry in weekData.entries) {
      if (entry.key == 'week') continue;

      final periodsList =
          (entry.value as List<dynamic>?)
              ?.map((p) => TimetablePeriod.fromMap(p as Map<String, dynamic>))
              .toList() ??
          [];

      weekMap[entry.key] = periodsList;
    }

    return AcademicTimetable(week: weekMap);
  }

  static AcademicTimetable fromJsonString(String jsonString) {
    Map<String, dynamic> json = {};
    try {
      if (jsonString.isNotEmpty) {
        // For now, return empty structure - will implement proper JSON parsing later
        json = {};
      }
    } catch (e) {
      // Return empty timetable if parsing fails
    }

    return AcademicTimetable.fromMap(json);
  }
}
