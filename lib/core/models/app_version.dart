import 'dart:convert';

/// Model representing an app version for the in-app update system
class AppVersion {
  final String id;
  final String version;
  final String apkUrl;
  final bool forceUpdate;
  final String? changelog;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppVersion({
    required this.id,
    required this.version,
    required this.apkUrl,
    required this.forceUpdate,
    this.changelog,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create AppVersion from Supabase map
  factory AppVersion.fromMap(Map<String, dynamic> map) {
    return AppVersion(
      id: (map['id'] ?? '').toString(),
      version: (map['version'] ?? '').toString(),
      apkUrl: (map['apk_url'] ?? '').toString(),
      forceUpdate: map['force_update'] is bool
          ? map['force_update'] as bool
          : false,
      changelog: map['changelog']?.toString(),
      createdAt:
          DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((map['updated_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  /// Create AppVersion from JSON string
  factory AppVersion.fromJson(String source) {
    return AppVersion.fromMap(
      Map<String, dynamic>.from(jsonDecode(source) as Map),
    );
  }

  /// Convert to Map for Supabase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'version': version,
      'apk_url': apkUrl,
      'force_update': forceUpdate,
      if (changelog != null) 'changelog': changelog,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Convert to JSON string
  String toJson() => jsonEncode(toMap());

  /// Create a copy with updated values
  AppVersion copyWith({
    String? id,
    String? version,
    String? apkUrl,
    bool? forceUpdate,
    String? changelog,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppVersion(
      id: id ?? this.id,
      version: version ?? this.version,
      apkUrl: apkUrl ?? this.apkUrl,
      forceUpdate: forceUpdate ?? this.forceUpdate,
      changelog: changelog ?? this.changelog,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppVersion &&
        other.id == id &&
        other.version == version &&
        other.apkUrl == apkUrl &&
        other.forceUpdate == forceUpdate &&
        other.changelog == changelog &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      version,
      apkUrl,
      forceUpdate,
      changelog,
      createdAt,
      updatedAt,
    );
  }

  @override
  String toString() {
    return 'AppVersion(id: $id, version: $version, apkUrl: $apkUrl, forceUpdate: $forceUpdate, changelog: $changelog, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// Extension for version comparison
extension AppVersionComparison on AppVersion {
  /// Compare this version with another version string
  /// Returns:
  /// - 1 if this version is newer
  /// - 0 if versions are equal
  /// - -1 if this version is older
  int compareTo(String otherVersion) {
    return _compareVersions(version, otherVersion);
  }

  /// Check if this version is newer than the given version
  bool isNewerThan(String otherVersion) {
    return compareTo(otherVersion) > 0;
  }

  /// Check if this version is older than the given version
  bool isOlderThan(String otherVersion) {
    return compareTo(otherVersion) < 0;
  }

  /// Check if this version is equal to the given version
  bool isEqualTo(String otherVersion) {
    return compareTo(otherVersion) == 0;
  }

  /// Compare two version strings using semantic versioning
  int _compareVersions(String version1, String version2) {
    final v1Parts = version1.split('.').map(int.tryParse).toList();
    final v2Parts = version2.split('.').map(int.tryParse).toList();

    // Handle invalid version formats
    if (v1Parts.any((part) => part == null) ||
        v2Parts.any((part) => part == null)) {
      // Fallback to string comparison if version format is invalid
      return version1.compareTo(version2);
    }

    // Compare each part of the version
    final maxLength = v1Parts.length > v2Parts.length
        ? v1Parts.length
        : v2Parts.length;

    for (int i = 0; i < maxLength; i++) {
      final v1Part = i < v1Parts.length ? v1Parts[i]! : 0;
      final v2Part = i < v2Parts.length ? v2Parts[i]! : 0;

      if (v1Part > v2Part) return 1;
      if (v1Part < v2Part) return -1;
    }

    return 0;
  }
}
