enum UserRole {
  student,
  faculty,
  principal,
  admin;

  String get displayName {
    switch (this) {
      case UserRole.student:
        return 'Student';

      case UserRole.faculty:
        return 'Faculty';

      case UserRole.principal:
        return 'Principal';

      case UserRole.admin:
        return 'Admin';
    }
  }

  String get value {
    switch (this) {
      case UserRole.student:
        return 'student';

      case UserRole.faculty:
        return 'faculty';

      case UserRole.principal:
        return 'principal';

      case UserRole.admin:
        return 'admin';
    }
  }

  static UserRole fromString(String value) {
    switch (value.toLowerCase()) {
      case 'student':
        return UserRole.student;

      case 'faculty':
        return UserRole.faculty;

      case 'principal':
        return UserRole.principal;

      case 'admin':
        return UserRole.admin;

      default:
        return UserRole.student;
    }
  }

  bool get canEditTimetable {
    return this == UserRole.faculty ||
        this == UserRole.principal ||
        this == UserRole.admin;
  }

  bool get canManageUsers {
    return this == UserRole.admin;
  }

  bool get canPublishNotices {
    return this == UserRole.faculty ||
        this == UserRole.principal ||
        this == UserRole.admin;
  }

  bool get canUploadAssignments {
    return this == UserRole.faculty ||
        this == UserRole.principal ||
        this == UserRole.admin;
  }
}