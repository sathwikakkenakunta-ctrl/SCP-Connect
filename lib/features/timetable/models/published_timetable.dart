class PublishedTimetable {
  final String id;
  final String title;
  final String branch;
  final String year;
  final String? timetableData;
  final String? fileUrl;
  final String? fileType;
  final String createdBy;
  final DateTime uploadedAt;

  const PublishedTimetable({
    required this.id,
    required this.title,
    required this.branch,
    required this.year,
    this.timetableData,
    this.fileUrl,
    this.fileType,
    required this.createdBy,
    required this.uploadedAt,
  });

  factory PublishedTimetable.fromMap(Map<String, dynamic> map) {
    return PublishedTimetable(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      branch: map['branch']?.toString() ?? '',
      year: map['year']?.toString() ?? '',
      timetableData: map['timetable_data']?.toString(),
      fileUrl: map['file_url']?.toString(),
      fileType: map['file_type']?.toString(),
      createdBy: map['created_by']?.toString() ?? '',
      uploadedAt: map['uploaded_at'] != null
          ? DateTime.parse(map['uploaded_at'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'branch': branch,
      'year': year,
      'timetable_data': timetableData,
      'file_url': fileUrl,
      'file_type': fileType,
      'created_by': createdBy,
      'uploaded_at': uploadedAt.toIso8601String(),
    };
  }

  String get fileExtension {
    if (fileType == null) return '';
    switch (fileType!.toLowerCase()) {
      case 'pdf':
        return 'PDF';
      case 'png':
        return 'PNG';
      case 'jpg':
        return 'JPG';
      default:
        return fileType!.toUpperCase();
    }
  }
}
