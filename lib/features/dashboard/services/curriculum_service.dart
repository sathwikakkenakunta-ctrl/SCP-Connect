import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/curriculum_pdf.dart';

class CurriculumService {
  CurriculumService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<CurriculumPdf>> fetchByRegulationAndBranch({
    required String regulation,
    required String branch,
  }) async {
    final rows = await _client
        .from('curriculum')
        .select('id, regulation, branch, title, file_url')
        .eq('regulation', regulation.trim())
        .eq('branch', branch.trim());

    return _mapAndSort(rows);
  }

  List<CurriculumPdf> _mapAndSort(List<dynamic> rows) {
    final items =
        rows
            .map<CurriculumPdf>(
              (item) => CurriculumPdf.fromMap(Map<String, dynamic>.from(item)),
            )
            .where((item) => item.title.isNotEmpty && item.fileUrl.isNotEmpty)
            .toList()
          ..sort(_sortBySemesterTitle);

    return items;
  }

  int _sortBySemesterTitle(CurriculumPdf first, CurriculumPdf second) {
    final firstSemester = _semesterNumber(first.title);
    final secondSemester = _semesterNumber(second.title);

    if (firstSemester != secondSemester) {
      return firstSemester.compareTo(secondSemester);
    }

    return first.title.toLowerCase().compareTo(second.title.toLowerCase());
  }

  int _semesterNumber(String title) {
    final match = RegExp(r'(\d+)').firstMatch(title);

    if (match == null) {
      return 999;
    }

    return int.tryParse(match.group(1) ?? '') ?? 999;
  }
}
