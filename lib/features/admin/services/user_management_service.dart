import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/profile.dart';
import '../../../models/user_role.dart';

class UserManagementService {
  UserManagementService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Profile>> fetchProfiles() async {
    final response = await _client
        .from('profiles')
        .select()
        .order('name', ascending: true);

    return (response as List<dynamic>)
        .map((item) => Profile.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> updateRole({
    required String profileId,
    required UserRole role,
  }) async {
    await _client.from('profiles').update({
      'role': role.value,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', profileId);
  }
}
