import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/services/auth_service.dart';
import '../models/profile.dart';
import '../models/user_role.dart';

class RoleProvider {
  final AuthService _authService;

  RoleProvider(this._authService);

  Future<UserRole> getCurrentRole() async {
    final user = _authService.currentUser;

    if (user == null) {
      return UserRole.student;
    }

    final profile = await _fetchProfile(user.id);

    return profile.role;
  }

  Future<Profile> getCurrentProfile() async {
    final user = _authService.currentUser;

    if (user == null) {
      return _defaultProfile('');
    }

    return await _fetchProfile(user.id);
  }

  Future<RoleAccess> getCurrentAccess() async {
    final profile = await getCurrentProfile();
    return RoleAccess(profile);
  }

  Future<Profile> _fetchProfile(String userId) async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) {
        return _defaultProfile(userId);
      }

      return Profile.fromMap(response);
    } catch (error) {
      debugPrint(
        'Error fetching profile: $error',
      );

      return _defaultProfile(userId);
    }
  }

  Profile _defaultProfile(String userId) {
    return Profile(
      id: userId,
      name: '',
      email: _authService.currentUser?.email ?? '',
      role: UserRole.student,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}

class RoleAccess {
  final Profile profile;

  const RoleAccess(this.profile);

  UserRole get role => profile.role;

  bool get isStudent => role == UserRole.student;
  bool get isFaculty => role == UserRole.faculty;
  bool get isPrincipal => role == UserRole.principal;
  bool get isAdmin => role == UserRole.admin;

  bool get canEditAssignments =>
      _hasPermission('assignments.write') || role.canUploadAssignments;
  bool get canEditTimetable =>
      _hasPermission('timetable.write') || role.canEditTimetable;
  bool get canManageNotices =>
      _hasPermission('notices.write') || role.canPublishNotices;
  bool get canManageUsers =>
      _hasPermission('users.manage') || role.canManageUsers;

  bool get canUseAdminWorkspace => canManageUsers || isAdmin;

  bool _hasPermission(String key) {
    final value = profile.permissions[key];
    if (value is bool) {
      return value;
    }
    if (value is String) {
      return value.toLowerCase() == 'true';
    }
    return false;
  }
}
