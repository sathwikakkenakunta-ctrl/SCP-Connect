import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfile {
  final String name;
  final String email;
  final String pin;

  const UserProfile({
    required this.name,
    required this.email,
    required this.pin,
  });

  factory UserProfile.fromUser(User? user) {
    final email = user?.email?.trim();
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final emailName = _nameFromEmail(email);
    final pin = _metadataString(metadata, const [
      'pin',
      'roll_no',
      'rollNo',
    ]);
    final name = _metadataString(metadata, const [
      'full_name',
      'fullName',
      'name',
      'display_name',
      'displayName',
    ]);

    return UserProfile(
      name: name ?? emailName ?? 'Student',
      email: email?.isNotEmpty == true ? email! : 'No email available',
      pin: pin ?? 'Not set',
    );
  }

  String get initials {
    final parts = name
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return 'S';
    }

    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  static String? _metadataString(
    Map<String, dynamic> metadata,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = metadata[key]?.toString().trim();
      if (value != null && value.isNotEmpty) {
        return value;
      }
    }

    return null;
  }

  static String? _nameFromEmail(String? email) {
    if (email == null || email.isEmpty) {
      return null;
    }

    final localPart = email.split('@').first.trim();
    if (localPart.isEmpty) {
      return null;
    }

    return localPart
        .split(RegExp(r'[._\-\s]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }
}
