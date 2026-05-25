import 'dart:io';

import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../theme/app_theme.dart';
import '../services/download_service.dart';

class PdfViewerScreen extends StatefulWidget {
  final String title;
  final String? pdfUrl;
  final String? localFilePath;
  final String? cacheFileName;

  const PdfViewerScreen({
    super.key,
    required this.title,
    this.pdfUrl,
    this.localFilePath,
    this.cacheFileName,
  }) : assert(
         pdfUrl != null || localFilePath != null,
         'Either pdfUrl or localFilePath must be provided.',
       );

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final PdfViewerController _pdfViewerController = PdfViewerController();
  final DownloadService _downloadService = DownloadService();

  Future<_ResolvedPdf>? _resolvedPdfFuture;
  bool _hasViewerError = false;
  String? _viewerErrorMessage;
  double? _downloadProgress;
  int _totalPages = 0;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _startResolve();
  }

  @override
  void dispose() {
    _pdfViewerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
        actions: [
          IconButton(
            tooltip: 'Previous page',
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
            onPressed: _hasViewerError || _currentPage <= 1
                ? null
                : () => _pdfViewerController.previousPage(),
          ),
          IconButton(
            tooltip: 'Next page',
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            onPressed:
                _hasViewerError ||
                    _totalPages == 0 ||
                    _currentPage >= _totalPages
                ? null
                : () => _pdfViewerController.nextPage(),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<_ResolvedPdf>(
          future: _resolvedPdfFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return _PdfLoadingState(
                title: widget.title,
                progress: _downloadProgress,
              );
            }

            if (snapshot.hasError) {
              return _PdfErrorState(
                title: widget.title,
                message: snapshot.error.toString(),
                onRetry: _retryResolve,
              );
            }

            final resolvedPdf = snapshot.data;
            if (resolvedPdf == null) {
              return _PdfErrorState(
                title: widget.title,
                message: 'Unable to prepare this PDF.',
                onRetry: _retryResolve,
              );
            }

            if (_hasViewerError) {
              return _PdfErrorState(
                title: widget.title,
                message: _viewerErrorMessage ?? 'Unable to open this PDF.',
                onRetry: _retryResolve,
              );
            }

            return Stack(
              children: [
                RepaintBoundary(
                  child: SfPdfViewer.file(
                    File(resolvedPdf.localPath),
                    controller: _pdfViewerController,
                    canShowScrollHead: false,
                    canShowScrollStatus: false,
                    canShowPaginationDialog: false,
                    enableDoubleTapZooming: false,
                    enableTextSelection: false,
                    interactionMode: PdfInteractionMode.pan,
                    pageLayoutMode: PdfPageLayoutMode.continuous,
                    onDocumentLoaded: (details) {
                      final pageNumber = _pdfViewerController.pageNumber <= 0
                          ? 1
                          : _pdfViewerController.pageNumber;
                      setState(() {
                        _totalPages = details.document.pages.count;
                        _currentPage = pageNumber;
                      });
                    },
                    onPageChanged: (details) {
                      if (_currentPage == details.newPageNumber) {
                        return;
                      }
                      setState(() {
                        _currentPage = details.newPageNumber;
                      });
                    },
                    onDocumentLoadFailed: _handleLoadFailed,
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: RepaintBoundary(
                    child: _ViewerSourceChip(
                      fromCache: resolvedPdf.fromCache,
                      currentPage: _currentPage,
                      totalPages: _totalPages,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<_ResolvedPdf> _resolvePdf() async {
    final localPath = widget.localFilePath;
    if (localPath != null && localPath.trim().isNotEmpty) {
      final file = File(localPath);
      if (!await file.exists() || await file.length() == 0) {
        throw FileSystemException('Cached PDF is missing or empty.', localPath);
      }

      return _ResolvedPdf(localPath: file.path, fromCache: true);
    }

    final url = widget.pdfUrl;
    if (url == null || url.trim().isEmpty) {
      throw const FileSystemException('PDF URL is missing.');
    }

    final result = await _downloadService.getOrDownloadPdfFromUrl(
      url: url,
      fileName: widget.cacheFileName,
      onProgress: (progress) {
        if (!mounted) {
          return;
        }

        if (progress < 1 &&
            _downloadProgress != null &&
            (progress - _downloadProgress!).abs() < 0.03) {
          return;
        }
        setState(() {
          _downloadProgress = progress;
        });
      },
    );

    return _ResolvedPdf(
      localPath: result.filePath,
      fromCache: result.fromCache,
    );
  }

  void _retryResolve() {
    setState(_startResolve);
  }

  void _startResolve() {
    _hasViewerError = false;
    _viewerErrorMessage = null;
    _downloadProgress = widget.localFilePath == null ? 0 : null;
    _totalPages = 0;
    _currentPage = 0;
    _resolvedPdfFuture = _resolvePdf();
  }

  void _handleLoadFailed(PdfDocumentLoadFailedDetails details) {
    setState(() {
      _hasViewerError = true;
      _viewerErrorMessage = details.description;
    });
  }
}

class _ResolvedPdf {
  final String localPath;
  final bool fromCache;

  const _ResolvedPdf({required this.localPath, required this.fromCache});
}

class _PdfLoadingState extends StatelessWidget {
  final String title;
  final double? progress;

  const _PdfLoadingState({required this.title, required this.progress});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = progress;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.powderBlue.withValues(alpha: 0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.powderBlueDark.withValues(alpha: 0.1),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.picture_as_pdf_rounded,
                color: AppTheme.powderBlueDark,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                value == null
                    ? 'Preparing local PDF...'
                    : value >= 1
                    ? 'Opening cached PDF...'
                    : 'Saving PDF for faster viewing...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: value?.clamp(0.0, 1.0).toDouble(),
                  minHeight: 8,
                  color: AppTheme.powderBlueDark,
                  backgroundColor: AppTheme.powderBlue.withValues(alpha: 0.18),
                ),
              ),
              if (value != null) ...[
                const SizedBox(height: 10),
                Text(
                  '${(value.clamp(0.0, 1.0) * 100).round()}%',
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewerSourceChip extends StatelessWidget {
  final bool fromCache;
  final int currentPage;
  final int totalPages;

  const _ViewerSourceChip({
    required this.fromCache,
    required this.currentPage,
    required this.totalPages,
  });

  @override
  Widget build(BuildContext context) {
    final pageLabel = totalPages > 0 ? '$currentPage / $totalPages' : 'Ready';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.powderBlue.withValues(alpha: 0.24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            const Icon(
              Icons.offline_pin_rounded,
              color: AppTheme.powderBlueDark,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                fromCache ? 'Local cached PDF' : 'Saved locally',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              pageLabel,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PdfErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const _PdfErrorState({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.powderBlue.withValues(alpha: 0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.powderBlueDark.withValues(alpha: 0.1),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.picture_as_pdf_rounded,
                color: AppTheme.powderBlueDark,
                size: 48,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
