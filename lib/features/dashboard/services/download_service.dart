import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class DownloadResult {
  final String filePath;
  final int bytes;
  final bool fromCache;

  const DownloadResult({
    required this.filePath,
    required this.bytes,
    required this.fromCache,
  });
}

class DownloadService {
  DownloadService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  Future<DownloadResult> getOrDownloadPdf({
    required String url,
    required String fileName,
    void Function(double progress)? onProgress,
  }) async {
    final file = await cachedPdfFile(fileName);

    if (await _isUsablePdf(file)) {
      final bytes = await file.length();
      onProgress?.call(1);

      return DownloadResult(filePath: file.path, bytes: bytes, fromCache: true);
    }

    if (await file.exists()) {
      await file.delete();
    }

    await file.parent.create(recursive: true);
    final temporaryFile = File('${file.path}.download');

    if (await temporaryFile.exists()) {
      await temporaryFile.delete();
    }

    try {
      await _dio.download(
        url,
        temporaryFile.path,
        options: Options(
          followRedirects: true,
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 2),
          sendTimeout: const Duration(seconds: 30),
          validateStatus: (status) => status != null && status >= 200 && status < 300,
        ),
        onReceiveProgress: (received, total) {
          if (total <= 0) {
            return;
          }

          onProgress?.call((received / total).clamp(0, 1).toDouble());
        },
      );

      if (!await _isUsablePdf(temporaryFile)) {
        throw const FileSystemException('Downloaded PDF is empty or invalid.');
      }

      if (await file.exists()) {
        await file.delete();
      }

      await temporaryFile.rename(file.path);
    } catch (_) {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }

      rethrow;
    }

    final bytes = await file.length();
    onProgress?.call(1);

    return DownloadResult(filePath: file.path, bytes: bytes, fromCache: false);
  }

  Future<DownloadResult> getOrDownloadPdfFromUrl({
    required String url,
    String? fileName,
    void Function(double progress)? onProgress,
  }) {
    return getOrDownloadPdf(
      url: url,
      fileName: fileName ?? cacheFileNameFromUrl(url),
      onProgress: onProgress,
    );
  }

  Future<File> cachedPdfFile(String fileName) async {
    final directory = await _curriculumDirectory();
    final sanitizedFileName = _sanitizeFileName(fileName);

    return File('${directory.path}${Platform.pathSeparator}$sanitizedFileName');
  }

  Future<OpenResult> openCachedPdfExternally(String filePath) {
    return OpenFilex.open(filePath);
  }

  String cacheFileNameFromUrl(String url) {
    final uri = Uri.tryParse(url);
    final pathSegments = uri?.pathSegments ?? const <String>[];
    final lastSegment = pathSegments.isEmpty ? '' : pathSegments.last;
    final decodedName = Uri.decodeComponent(lastSegment);

    if (decodedName.trim().isNotEmpty) {
      return decodedName;
    }

    return 'cloudinary_${url.hashCode}.pdf';
  }

  Future<bool> _isUsablePdf(File file) async {
    if (!await file.exists()) {
      return false;
    }

    final length = await file.length();
    return length > 0;
  }

  Future<Directory> _curriculumDirectory() async {
    final appDirectory = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${appDirectory.path}${Platform.pathSeparator}SmartERP'
      '${Platform.pathSeparator}Curriculum',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  String _sanitizeFileName(String value) {
    final normalized = value
        .trim()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '');

    if (normalized.isEmpty) {
      return 'curriculum.pdf';
    }

    if (normalized.toLowerCase().endsWith('.pdf')) {
      return normalized;
    }

    return '$normalized.pdf';
  }
}
