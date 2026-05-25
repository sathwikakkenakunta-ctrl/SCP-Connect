class CurriculumPdf {
  final String id;
  final String regulation;
  final String branch;
  final String title;
  final String fileUrl;

  const CurriculumPdf({
    required this.id,
    required this.regulation,
    required this.branch,
    required this.title,
    required this.fileUrl,
  });

  factory CurriculumPdf.fromMap(Map<String, dynamic> map) {
    return CurriculumPdf(
      id: (map['id'] ?? '').toString(),
      regulation: (map['regulation'] ?? '').toString(),
      branch: (map['branch'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      fileUrl: (map['file_url'] ?? '').toString(),
    );
  }
}
