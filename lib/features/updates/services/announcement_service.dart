import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/announcement.dart';

class AnnouncementService {
  final SupabaseClient _supabase;

  AnnouncementService(this._supabase);

  Future<List<Announcement>> getAnnouncements({String? targetRole}) async {
    try {
      final response = await _supabase
          .from('college_updates')
          .select('*')
          .order('is_pinned', ascending: false)
          .order('created_at', ascending: false);

      final announcements = (response as List)
          .map((json) => Announcement.fromJson(json as Map<String, dynamic>))
          .toList();

      // Filter by target_role if specified
      if (targetRole != null && targetRole != 'all') {
        return announcements
            .where(
              (announcement) =>
                  announcement.targetRole == 'all' ||
                  announcement.targetRole == targetRole,
            )
            .toList();
      }

      return announcements;
    } catch (e) {
      throw Exception('Failed to load announcements: $e');
    }
  }

  Future<List<Announcement>> getRecentAnnouncements({
    int limit = 5,
    String? targetRole,
  }) async {
    try {
      final response = await _supabase
          .from('college_updates')
          .select('*')
          .order('is_pinned', ascending: false)
          .order('created_at', ascending: false);

      final announcements = (response as List)
          .map((json) => Announcement.fromJson(json as Map<String, dynamic>))
          .toList();

      // Filter by target_role if specified
      if (targetRole != null && targetRole != 'all') {
        announcements.retainWhere(
          (announcement) =>
              announcement.targetRole == 'all' ||
              announcement.targetRole == targetRole,
        );
      }

      return announcements.take(limit).toList();
    } catch (e) {
      throw Exception('Failed to load recent announcements: $e');
    }
  }

  Future<Announcement?> getAnnouncementById(String id) async {
    try {
      final response = await _supabase
          .from('college_updates')
          .select('*')
          .eq('id', id)
          .single();

      return Announcement.fromJson(response);
    } catch (e) {
      throw Exception('Failed to load announcement: $e');
    }
  }

  Future<void> createAnnouncement({
    required String title,
    required String message,
    required String priority,
    required String targetRole,
    bool isPinned = false,
    String? attachmentUrl,
    String? createdBy,
  }) async {
    try {
      await _supabase.from('college_updates').insert({
        'title': title,
        'message': message,
        'priority': priority,
        'target_role': targetRole,
        'is_pinned': isPinned,
        'attachment_url': attachmentUrl,
        'created_by': createdBy,
      });
    } catch (e) {
      throw Exception('Failed to create announcement: $e');
    }
  }

  Future<void> updateAnnouncement({
    required String id,
    String? title,
    String? message,
    String? priority,
    String? targetRole,
    bool? isPinned,
    String? attachmentUrl,
  }) async {
    try {
      final updateData = <String, dynamic>{};

      if (title != null) updateData['title'] = title;
      if (message != null) updateData['message'] = message;
      if (priority != null) updateData['priority'] = priority;
      if (targetRole != null) updateData['target_role'] = targetRole;
      if (isPinned != null) updateData['is_pinned'] = isPinned;
      if (attachmentUrl != null) updateData['attachment_url'] = attachmentUrl;

      await _supabase.from('college_updates').update(updateData).eq('id', id);
    } catch (e) {
      throw Exception('Failed to update announcement: $e');
    }
  }

  Future<void> deleteAnnouncement(String id) async {
    try {
      await _supabase.from('college_updates').delete().eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete announcement: $e');
    }
  }
}
