class Notice {
  final String id;
  final String title;
  final String description;
  final String postedBy;
  final String? targetBranch;
  final String? targetYear;
  final DateTime createdAt;

  const Notice({
    required this.id,
    required this.title,
    required this.description,
    required this.postedBy,
    this.targetBranch,
    this.targetYear,
    required this.createdAt,
  });

  factory Notice.fromMap(Map<String, dynamic> map) {
    return Notice(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      postedBy: map['posted_by']?.toString() ?? '',
      targetBranch: map['target_branch']?.toString(),
      targetYear: map['target_year']?.toString(),
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'posted_by': postedBy,
      'target_branch': targetBranch,
      'target_year': targetYear,
      'created_at': createdAt.toIso8601String(),
    };
  }

  String get targetDisplay {
    final parts = <String>[];
    if (targetBranch?.isNotEmpty == true) {
      parts.add(targetBranch!);
    }
    if (targetYear?.isNotEmpty == true) {
      parts.add('Year $targetYear');
    }
    if (parts.isEmpty) {
      return 'All Students';
    }
    return parts.join(' - ');
  }

  bool isTargetedToUser(String? userBranch, String? userYear) {
    // If no targeting specified, it's for everyone
    if ((targetBranch?.isEmpty ?? true) && (targetYear?.isEmpty ?? true)) {
      return true;
    }

    // Check branch match
    final branchMatch =
        targetBranch?.isEmpty == true ||
        targetBranch?.toLowerCase() == userBranch?.toLowerCase();

    // Check year match
    final yearMatch = targetYear?.isEmpty == true || targetYear == userYear;

    return branchMatch && yearMatch;
  }
}
