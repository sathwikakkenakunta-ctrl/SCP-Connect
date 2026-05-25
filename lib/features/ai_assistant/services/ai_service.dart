class AiService {
  static Future<String> getResponse(String input) async {
    await Future.delayed(const Duration(milliseconds: 800));

    final text = input.toLowerCase();

    // ERP COMMAND SYSTEM (IMPORTANT)
    if (text.contains("attendance")) {
      return "📊 Attendance: 92% present today. 3 absentees detected.";
    }

    if (text.contains("timetable")) {
      return "📅 Your timetable is ready. Next class: Data Structures at 10:30 AM.";
    }

    if (text.contains("assignment")) {
      return "📝 You have 2 pending assignments due tomorrow.";
    }

    if (text.contains("fees")) {
      return "💰 Fees status: Paid for this semester. No dues pending.";
    }

    // fallback AI response
    return "I analyzed your request: \"$input\".\nSystem is processing ERP data...";

    // later replace with OpenAI API here
  }
}