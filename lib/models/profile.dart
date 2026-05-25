import 'user_role.dart';

class Profile {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? branch;
  final String? year;
  final List<String> subjects;
  final Map<String, dynamic> permissions;
  final String? pin;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Profile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.branch,
    this.year,
    this.subjects = const [],
    this.permissions = const {},
    this.pin,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: UserRole.fromString(
        map['role'] ?? 'student',
      ),
      branch: map['branch'],
      year: map['year']?.toString(),
      subjects: _stringList(map['subjects']),
      permissions: _permissionMap(map['permissions']),
      pin: map['pin'],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.value,
      'branch': branch,
      'year': year,
      'subjects': subjects,
      'permissions': permissions,
      'pin': pin,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Profile copyWith({
    String? name,
    String? email,
    UserRole? role,
    String? branch,
    String? year,
    List<String>? subjects,
    Map<String, dynamic>? permissions,
    String? pin,
  }) {
    return Profile(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      branch: branch ?? this.branch,
      year: year ?? this.year,
      subjects: subjects ?? this.subjects,
      permissions: permissions ?? this.permissions,
      pin: pin ?? this.pin,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static List<String> _stringList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      return value
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    return const [];
  }

  static Map<String, dynamic> _permissionMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }

    return const {};
  }
}
