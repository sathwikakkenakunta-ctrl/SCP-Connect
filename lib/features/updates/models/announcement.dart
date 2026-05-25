class Announcement {
  final String id;
  final String title;
  final String message;
  final String priority;
  final String targetRole;
  final bool isPinned;
  final String? attachmentUrl;
  final String? createdBy;
  final DateTime createdAt;

  const Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.priority,
    required this.targetRole,
    this.isPinned = false,
    this.attachmentUrl,
    this.createdBy,
    required this.createdAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      priority: json['priority'] as String,
      targetRole: json['target_role'] as String,
      isPinned: json['is_pinned'] as bool? ?? false,
      attachmentUrl: json['attachment_url'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'priority': priority,
      'target_role': targetRole,
      'is_pinned': isPinned,
      'attachment_url': attachmentUrl,
      'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // Helper getter for backward compatibility
  String get description => message;

  // Helper method to check if announcement has attachment
  bool get hasAttachment => attachmentUrl != null && attachmentUrl!.isNotEmpty;
}
