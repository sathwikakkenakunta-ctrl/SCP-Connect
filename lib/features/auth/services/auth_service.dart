import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get current user
  User? get currentUser => _supabase.auth.currentUser;

  // Get auth state stream
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // Sign in with email and password
  Future<AuthResponse> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.session == null || response.user == null) {
        throw const AuthException('Invalid email or password.');
      }

      await _ensureProfile(user: response.user!, email: email);

      return response;
    } on AuthException catch (error) {
      throw Exception(error.message);
    } on PostgrestException catch (error) {
      throw Exception(
        'Login succeeded, but profile setup failed: ${error.message}',
      );
    } catch (error) {
      throw Exception(
        'Unable to login. Please check your connection and try again.',
      );
    }
  }

  // Sign up with email and password
  Future<AuthResponse> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? name,
  }) async {
    try {
      final metadata = name != null && name.isNotEmpty
          ? {'name': name.trim()}
          : <String, dynamic>{};

      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: metadata,
      );

      if (response.user == null) {
        throw const AuthException(
          'Could not create account. Please try again.',
        );
      }

      if (response.user!.identities?.isEmpty ?? false) {
        throw const AuthException(
          'This email is already registered. Please login.',
        );
      }

      await _ensureProfile(user: response.user!, email: email, name: name);

      return response;
    } on AuthException catch (error) {
      throw Exception(error.message);
    } on PostgrestException catch (error) {
      try {
        await _supabase.auth.signOut();
      } catch (_) {}

      throw Exception(
        'Account created, but profile setup failed: ${error.message}',
      );
    } catch (error) {
      throw Exception(
        'Unable to create account. Please check your connection and try again.',
      );
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (error) {
      throw Exception('Sign out failed: ${error.toString()}');
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } catch (error) {
      throw Exception('Password reset failed: ${error.toString()}');
    }
  }

  Future<void> _ensureProfile({
    required User user,
    required String email,
    String? name,
  }) async {
    final now = DateTime.now().toIso8601String();
    final trimmedName = name?.trim();
    final metadataName = user.userMetadata?['name']?.toString().trim();
    final displayName = trimmedName?.isNotEmpty == true
        ? trimmedName!
        : (metadataName?.isNotEmpty == true ? metadataName! : '');

    final existingProfile = await _supabase
        .from('profiles')
        .select('id')
        .eq('id', user.id)
        .maybeSingle();

    if (existingProfile != null) {
      final updates = <String, dynamic>{
        'email': user.email ?? email.trim(),
        'updated_at': now,
      };

      if (displayName.isNotEmpty) {
        updates['name'] = displayName;
      }

      await _supabase.from('profiles').update(updates).eq('id', user.id);
      return;
    }

    await _supabase.from('profiles').insert({
      'id': user.id,
      'name': displayName,
      'email': user.email ?? email.trim(),
      'role': 'student',
      'branch': '',
      'year': '',
      'subjects': <String>[],
      'permissions': <String, dynamic>{},
      'pin': '',
      'created_at': now,
      'updated_at': now,
    });
  }

  // Update student PIN in public.profiles table
  Future<void> updateStudentPin({required String studentPin}) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final pin = studentPin.trim();
      if (pin.isEmpty) {
        throw Exception('PIN cannot be empty');
      }

      if (pin.length < 4 || pin.length > 20) {
        throw Exception('PIN must be between 4 and 20 characters');
      }

      // Check if profile exists
      final existingProfile = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      // Create profile if it doesn't exist
      if (existingProfile == null) {
        print(
          '⚠️ updateStudentPin: Profile not found, creating profile for user: ${user.id}',
        );
        await Supabase.instance.client.from('profiles').insert({
          'id': user.id,
          'email': user.email ?? '',
          'name': '',
          'pin': pin,
          'role': 'student',
          'branch': '',
        });
      } else {
        // Update existing profile
        await Supabase.instance.client
            .from('profiles')
            .update({'pin': pin})
            .eq('id', user.id);
      }

      // Immediately fetch updated row again
      final refreshed = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      print('✅ updateStudentPin: PIN updated successfully');
      print('🔍 updateStudentPin: Refreshed row: ${refreshed.toString()}');
    } on PostgrestException catch (error) {
      print('❌ updateStudentPin: PostgrestException - ${error.message}');
      throw Exception('Failed to update PIN: ${error.message}');
    } catch (error) {
      print('❌ updateStudentPin: General error - ${error.toString()}');
      throw Exception('Failed to update PIN: ${error.toString()}');
    }
  }

  // Get student PIN from public.profiles table
  Future<String?> getStudentPin() async {
    try {
      final userId = currentUser?.id;
      print('🔍 getStudentPin: Current user ID: $userId');

      if (userId == null) {
        print('❌ getStudentPin: User not authenticated');
        return null;
      }

      print('🔍 getStudentPin: Querying profiles table for user: $userId');

      final response = await _supabase
          .from('profiles')
          .select('pin')
          .eq('id', userId)
          .maybeSingle();

      print('✅ getStudentPin: Response received: $response');

      if (response == null) {
        print('⚠️ getStudentPin: No profile found for user: $userId');
        return null;
      }

      final pin = response['pin'] as String?;
      print('✅ getStudentPin: PIN value: $pin');

      return pin;
    } on PostgrestException catch (error) {
      print('❌ getStudentPin: PostgrestException - ${error.message}');
      print('❌ getStudentPin: Error details: ${error.details}');
      print('❌ getStudentPin: Error hint: ${error.hint}');
      return null;
    } catch (error) {
      print('❌ getStudentPin: General error - ${error.toString()}');
      return null;
    }
  }

  // Update student name in public.profiles table
  Future<void> updateStudentName({required String studentName}) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final name = studentName.trim();
      if (name.isEmpty) {
        throw Exception('Name cannot be empty');
      }

      if (name.length < 2 || name.length > 50) {
        throw Exception('Name must be between 2 and 50 characters');
      }

      // Check if profile exists
      final existingProfile = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      // Create profile if it doesn't exist
      if (existingProfile == null) {
        print(
          '⚠️ updateStudentName: Profile not found, creating profile for user: ${user.id}',
        );
        await Supabase.instance.client.from('profiles').insert({
          'id': user.id,
          'email': user.email ?? '',
          'name': name,
          'pin': '',
          'role': 'student',
          'branch': '',
        });
      } else {
        // Update existing profile
        await Supabase.instance.client
            .from('profiles')
            .update({'name': name})
            .eq('id', user.id);
      }

      // Immediately fetch updated row again
      final refreshed = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      print('✅ updateStudentName: Name updated successfully');
      print('🔍 updateStudentName: Refreshed row: ${refreshed.toString()}');
    } on PostgrestException catch (error) {
      print('❌ updateStudentName: PostgrestException - ${error.message}');
      throw Exception('Failed to update name: ${error.message}');
    } catch (error) {
      print('❌ updateStudentName: General error - ${error.toString()}');
      throw Exception('Failed to update name: ${error.toString()}');
    }
  }

  // Get student name from public.profiles table
  Future<String?> getStudentName() async {
    try {
      final userId = currentUser?.id;
      print('🔍 getStudentName: Current user ID: $userId');

      if (userId == null) {
        print('❌ getStudentName: User not authenticated');
        return null;
      }

      print('🔍 getStudentName: Querying profiles table for user: $userId');

      final response = await _supabase
          .from('profiles')
          .select('name')
          .eq('id', userId)
          .maybeSingle();

      print('✅ getStudentName: Response received: $response');

      if (response == null) {
        print('⚠️ getStudentName: No profile found for user: $userId');
        return null;
      }

      final name = response['name'] as String?;
      print('✅ getStudentName: Name value: $name');

      return name;
    } on PostgrestException catch (error) {
      print('❌ getStudentName: PostgrestException - ${error.message}');
      print('❌ getStudentName: Error details: ${error.details}');
      print('❌ getStudentName: Error hint: ${error.hint}');
      return null;
    } catch (error) {
      print('❌ getStudentName: General error - ${error.toString()}');
      return null;
    }
  }

  // Check if user is authenticated
  bool get isAuthenticated => _supabase.auth.currentUser != null;
}
