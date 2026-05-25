import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../providers/role_provider.dart';
import '../models/published_timetable.dart';

class TimetableService {
  TimetableService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const String _columns =
      'id, title, branch, year, timetable_data, file_url, file_type, created_by, uploaded_at';

  Future<List<PublishedTimetable>> fetchForProfile(RoleAccess access) async {
    var query = _client.from('timetables').select(_columns);

    if (access.isStudent) {
      final branch = access.profile.branch?.trim() ?? '';
      final year = access.profile.year?.trim() ?? '';

      if (branch.isEmpty || year.isEmpty) {
        return const [];
      }

      query = query.eq('branch', branch).eq('year', year);
    } else if (access.isFaculty) {
      final branch = access.profile.branch?.trim();
      if (branch != null && branch.isNotEmpty) {
        query = query.eq('branch', branch);
      }
    }

    final response = await query.order('uploaded_at', ascending: false);

    return (response as List<dynamic>)
        .map((item) => PublishedTimetable.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> upsertTimetable({
    required String branch,
    required String year,
    required String title,
    required String createdBy,
    String? timetableData,
    String? fileUrl,
    String? fileType,
  }) async {
    await _client.from('timetables').upsert({
      'branch': branch.trim(),
      'year': year.trim(),
      'title': title.trim(),
      'timetable_data': _blankToNull(timetableData),
      'file_url': _blankToNull(fileUrl),
      'file_type': _blankToNull(fileType),
      'created_by': createdBy,
      'uploaded_at': DateTime.now().toIso8601String(),
    }, onConflict: 'branch,year');
  }

  Future<void> deleteTimetable(String id) async {
    await _client.from('timetables').delete().eq('id', id);
  }

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
