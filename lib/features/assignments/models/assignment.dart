class Assignment {
  final String id;
  final String title;
  final String description;
  final String uploadedBy;
  final String branch;
  final String year;
  final String subject;
  final DateTime? dueDate;
  final String? fileUrl;
  final String? fileType;
  final DateTime createdAt;

  const Assignment({
    required this.id,
    required this.title,
    required this.description,
    required this.uploadedBy,
    required this.branch,
    required this.year,
    required this.subject,
    this.dueDate,
    this.fileUrl,
    this.fileType,
    required this.createdAt,
  });

  factory Assignment.fromMap(Map<String, dynamic> map) {
    return Assignment(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      uploadedBy: map['uploaded_by']?.toString() ?? '',
      branch: map['branch']?.toString() ?? '',
      year: map['year']?.toString() ?? '',
      subject: map['subject']?.toString() ?? '',
      dueDate: map['due_date'] != null
          ? DateTime.tryParse(map['due_date'].toString())
          : null,
      fileUrl: map['file_url']?.toString(),
      fileType: map['file_type']?.toString(),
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
      'uploaded_by': uploadedBy,
      'branch': branch,
      'year': year,
      'subject': subject,
      'due_date': dueDate?.toIso8601String(),
      'file_url': fileUrl,
      'file_type': fileType,
      'created_at': createdAt.toIso8601String(),
    };
  }

  String get fileExtension {
    if (fileType == null) return '';
    switch (fileType!.toLowerCase()) {
      case 'pdf':
        return 'PDF';
      case 'docx':
        return 'DOCX';
      case 'ppt':
        return 'PPT';
      case 'zip':
        return 'ZIP';
      default:
        return fileType!.toUpperCase();
    }
  }
}
