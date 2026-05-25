import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../providers/role_provider.dart';
import '../../features/auth/services/auth_service.dart';

class FilePickerService {
  static const List<String> _assignmentAllowedTypes = [
    'pdf',
    'docx',
    'ppt',
    'zip',
  ];

  static const List<String> _timetableAllowedTypes = [
    'pdf',
    'png',
    'jpg',
    'jpeg',
  ];

  static Future<bool> checkPermissions() async {
    final authService = AuthService();
    final access = await RoleProvider(authService).getCurrentAccess();

    // Students cannot upload files
    if (access.isStudent) {
      return false;
    }

    // Faculty, Admin, Principal can upload
    return true;
  }

  static Future<FilePickerResult?> pickAssignmentFile() async {
    if (!await checkPermissions()) {
      return null;
    }

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _assignmentAllowedTypes,
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        return null;
      }

      final file = result.files.first;
      final filePath = file.path;

      if (filePath == null) {
        return null;
      }

      final fileType = _getFileType(filePath);
      if (!_assignmentAllowedTypes.contains(fileType)) {
        return null;
      }

      return FilePickerResult(
        path: filePath,
        name: file.name,
        type: fileType,
        size: file.size,
      );
    } catch (e) {
      debugPrint('File picker error: $e');
      return null;
    }
  }

  static Future<FilePickerResult?> pickTimetableFile() async {
    if (!await checkPermissions()) {
      return null;
    }

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _timetableAllowedTypes,
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        return null;
      }

      final file = result.files.first;
      final filePath = file.path;

      if (filePath == null) {
        return null;
      }

      final fileType = _getFileType(filePath);
      if (!_timetableAllowedTypes.contains(fileType)) {
        return null;
      }

      return FilePickerResult(
        path: filePath,
        name: file.name,
        type: fileType,
        size: file.size,
      );
    } catch (e) {
      debugPrint('File picker error: $e');
      return null;
    }
  }

  static String _getFileType(String? filePath) {
    if (filePath == null || filePath.isEmpty) {
      return '';
    }

    return filePath.toLowerCase().split('.').last;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }

  static bool isValidAssignmentType(String fileType) {
    return _assignmentAllowedTypes.contains(fileType.toLowerCase());
  }

  static bool isValidTimetableType(String fileType) {
    return _timetableAllowedTypes.contains(fileType.toLowerCase());
  }
}

class FilePickerResult {
  final String path;
  final String name;
  final String type;
  final int size;

  const FilePickerResult({
    required this.path,
    required this.name,
    required this.type,
    required this.size,
  });

  String get formattedSize => FilePickerService.formatFileSize(size);
  String get displayType => type.toUpperCase();
}
