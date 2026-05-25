import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../providers/role_provider.dart';
import '../models/assignment.dart';

class AssignmentService {
  AssignmentService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const String _columns =
      'id, title, description, uploaded_by, branch, year, subject, due_date, file_url, file_type, created_at';

  Future<List<Assignment>> fetchForProfile(RoleAccess access) async {
    final profile = access.profile;
    var query = _client.from('assignments').select(_columns);

    if (access.isStudent) {
      final branch = profile.branch?.trim() ?? '';
      final year = profile.year?.trim() ?? '';

      if (branch.isEmpty || year.isEmpty) {
        return const [];
      }

      query = query.eq('branch', branch).eq('year', year);
    } else if (access.isFaculty) {
      final branch = profile.branch?.trim();
      if (branch != null && branch.isNotEmpty) {
        query = query.eq('branch', branch);
      }
    }

    final response = await query.order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((item) => Assignment.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Assignment>> fetchForStudent({
    required String branch,
    required String year,
  }) async {
    final response = await _client
        .from('assignments')
        .select(_columns)
        .eq('branch', branch.trim())
        .eq('year', year.trim())
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((item) => Assignment.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Assignment>> fetchUploadedBy(String userId) async {
    final response = await _client
        .from('assignments')
        .select(_columns)
        .eq('uploaded_by', userId)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((item) => Assignment.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> uploadAssignment({
    required String title,
    required String description,
    required String uploadedBy,
    required String branch,
    required String year,
    required String subject,
    DateTime? dueDate,
    String? fileUrl,
    String? fileType,
  }) async {
    await _client.from('assignments').insert({
      'title': title.trim(),
      'description': description.trim(),
      'uploaded_by': uploadedBy,
      'branch': branch.trim(),
      'year': year.trim(),
      'subject': subject.trim(),
      'due_date': dueDate?.toIso8601String(),
      'file_url': _blankToNull(fileUrl),
      'file_type': _blankToNull(fileType),
    });
  }

  Future<void> updateAssignment({
    required String id,
    required String title,
    required String description,
    required String branch,
    required String year,
    required String subject,
    DateTime? dueDate,
    String? fileUrl,
    String? fileType,
  }) async {
    await _client
        .from('assignments')
        .update({
          'title': title.trim(),
          'description': description.trim(),
          'branch': branch.trim(),
          'year': year.trim(),
          'subject': subject.trim(),
          'due_date': dueDate?.toIso8601String(),
          'file_url': _blankToNull(fileUrl),
          'file_type': _blankToNull(fileType),
        })
        .eq('id', id);
  }

  Future<void> deleteAssignment(String id) async {
    await _client.from('assignments').delete().eq('id', id);
  }

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
