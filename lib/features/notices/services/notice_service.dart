import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../providers/role_provider.dart';
import '../models/notice.dart';

class NoticeService {
  NoticeService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const String _columns =
      'id, title, description, posted_by, target_branch, target_year, created_at';

  Future<List<Notice>> fetchForProfile(RoleAccess access) async {
    final response = await _client
        .from('notices')
        .select(_columns)
        .order('created_at', ascending: false);

    final notices = (response as List<dynamic>)
        .map((item) => Notice.fromMap(item as Map<String, dynamic>))
        .toList();

    if (!access.isStudent) {
      return notices;
    }

    final branch = access.profile.branch?.trim();
    final year = access.profile.year?.trim();

    return notices.where((notice) {
      return notice.isTargetedToUser(branch, year);
    }).toList();
  }

  Future<void> createNotice({
    required String title,
    required String description,
    required String postedBy,
    String? targetBranch,
    String? targetYear,
  }) async {
    await _client.from('notices').insert({
      'title': title.trim(),
      'description': description.trim(),
      'posted_by': postedBy,
      'target_branch': targetBranch?.trim(),
      'target_year': targetYear?.trim(),
    });
  }

  Future<void> updateNotice({
    required String id,
    required String title,
    required String description,
    String? targetBranch,
    String? targetYear,
  }) async {
    await _client
        .from('notices')
        .update({
          'title': title.trim(),
          'description': description.trim(),
          'target_branch': targetBranch?.trim(),
          'target_year': targetYear?.trim(),
        })
        .eq('id', id);
  }

  Future<void> deleteNotice(String id) async {
    await _client.from('notices').delete().eq('id', id);
  }
}
