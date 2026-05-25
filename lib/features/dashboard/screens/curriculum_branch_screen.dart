import 'package:flutter/material.dart';

import '../models/curriculum_pdf.dart';
import '../services/curriculum_service.dart';
import '../services/download_service.dart';
import '../widgets/semester_tile.dart';
import 'pdf_viewer_screen.dart';

class CurriculumBranchScreen extends StatefulWidget {
  final String regulation;
  final String branch;
  final String branchFullName;

  const CurriculumBranchScreen({
    super.key,
    required this.regulation,
    required this.branch,
    required this.branchFullName,
  });

  @override
  State<CurriculumBranchScreen> createState() => _CurriculumBranchScreenState();
}

class _CurriculumBranchScreenState extends State<CurriculumBranchScreen> {
  final CurriculumService _curriculumService = CurriculumService();
  final DownloadService _downloadService = DownloadService();

  late Future<List<CurriculumPdf>> _curriculumFuture;
  String? _viewingItemId;
  String? _downloadingItemId;
  double? _viewProgress;
  double? _downloadProgress;

  @override
  void initState() {
    super.initState();
    _curriculumFuture = _fetchCurriculum();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text('${widget.regulation} ${widget.branch}')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 380 ? 16.0 : 20.0;

            return RefreshIndicator(
              color: theme.colorScheme.primary,
              onRefresh: _reloadCurriculum,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      18,
                      horizontalPadding,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _BranchHeader(
                        regulation: widget.regulation,
                        branch: widget.branch,
                        branchFullName: widget.branchFullName,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      22,
                      horizontalPadding,
                      18,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Semesters',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'View or download ${widget.regulation} ${widget.branch} curriculum PDFs',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  FutureBuilder<List<CurriculumPdf>>(
                    future: _curriculumFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SliverFillRemaining(
                          hasScrollBody: false,
                          child: _CurriculumLoadingState(),
                        );
                      }

                      if (snapshot.hasError) {
                        return SliverFillRemaining(
                          hasScrollBody: false,
                          child: _CurriculumErrorState(
                            message: snapshot.error.toString(),
                            onRetry: _reloadCurriculum,
                          ),
                        );
                      }

                      final items = snapshot.data ?? const <CurriculumPdf>[];

                      if (items.isEmpty) {
                        return SliverFillRemaining(
                          hasScrollBody: false,
                          child: _CurriculumEmptyState(
                            regulation: widget.regulation,
                            branch: widget.branch,
                            onRetry: _reloadCurriculum,
                          ),
                        );
                      }

                      return SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          20,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final item = items[index];

                            return RepaintBoundary(
                              key: ValueKey(item.id),
                              child: SemesterTile(
                                title: item.title,
                                viewProgress: _viewingItemId == item.id
                                    ? _viewProgress
                                    : null,
                                downloadProgress: _downloadingItemId == item.id
                                    ? _downloadProgress
                                    : null,
                                onView: () => _viewPdf(context, item),
                                onDownload: () =>
                                    _downloadPdf(context: context, item: item),
                              ),
                            );
                          }, childCount: items.length),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<List<CurriculumPdf>> _fetchCurriculum() {
    return _curriculumService.fetchByRegulationAndBranch(
      regulation: widget.regulation,
      branch: widget.branch,
    );
  }

  Future<void> _reloadCurriculum() async {
    setState(() {
      _curriculumFuture = _fetchCurriculum();
    });

    await _curriculumFuture;
  }

  Future<void> _viewPdf(BuildContext context, CurriculumPdf item) async {
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _viewingItemId = item.id;
      _viewProgress = 0;
    });

    try {
      final result = await _downloadService.getOrDownloadPdf(
        url: item.fileUrl,
        fileName: _cacheFileName(item),
        onProgress: (progress) {
          if (!mounted || _viewingItemId != item.id) {
            return;
          }

          if (progress < 1 &&
              _viewProgress != null &&
              (progress - _viewProgress!).abs() < 0.03) {
            return;
          }
          setState(() => _viewProgress = progress);
        },
      );

      if (!context.mounted) {
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            title: item.title,
            localFilePath: result.filePath,
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Unable to open PDF: ${error.toString()}')),
      );
    } finally {
      if (mounted && _viewingItemId == item.id) {
        setState(() {
          _viewingItemId = null;
          _viewProgress = null;
        });
      }
    }
  }

  Future<void> _downloadPdf({
    required BuildContext context,
    required CurriculumPdf item,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _downloadingItemId = item.id;
      _downloadProgress = 0;
    });

    try {
      final result = await _downloadService.getOrDownloadPdf(
        url: item.fileUrl,
        fileName: _cacheFileName(item),
        onProgress: (progress) {
          if (!mounted || _downloadingItemId != item.id) {
            return;
          }

          if (progress < 1 &&
              _downloadProgress != null &&
              (progress - _downloadProgress!).abs() < 0.03) {
            return;
          }
          setState(() => _downloadProgress = progress);
        },
      );

      final status = result.fromCache ? 'Already saved' : 'Downloaded';

      messenger.showSnackBar(
        SnackBar(
          content: Text('$status ${item.title}'),
          action: SnackBarAction(
            label: 'Open',
            onPressed: () async {
              await _downloadService.openCachedPdfExternally(result.filePath);
            },
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Download failed: ${error.toString()}')),
      );
    } finally {
      if (mounted && _downloadingItemId == item.id) {
        setState(() {
          _downloadingItemId = null;
          _downloadProgress = null;
        });
      }
    }
  }

  String _cacheFileName(CurriculumPdf item) {
    return '${widget.regulation}_${widget.branch}_${item.title}';
  }
}

class _CurriculumLoadingState extends StatelessWidget {
  const _CurriculumLoadingState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            'Loading curriculum PDFs...',
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurriculumErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _CurriculumErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _StatePanel(
      icon: Icons.cloud_off_rounded,
      title: 'Unable to load curriculum',
      message: message,
      buttonLabel: 'Retry',
      onPressed: onRetry,
    );
  }
}

class _CurriculumEmptyState extends StatelessWidget {
  final String regulation;
  final String branch;
  final Future<void> Function() onRetry;

  const _CurriculumEmptyState({
    required this.regulation,
    required this.branch,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return _StatePanel(
      icon: Icons.folder_open_rounded,
      title: 'No curriculum PDFs found',
      message:
          'No records are available in Supabase for $regulation $branch yet.',
      buttonLabel: 'Refresh',
      onPressed: onRetry,
    );
  }
}

class _StatePanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final Future<void> Function() onPressed;

  const _StatePanel({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.colorScheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 46),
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
              onPressed: onPressed,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _BranchHeader extends StatelessWidget {
  final String regulation;
  final String branch;
  final String branchFullName;

  const _BranchHeader({
    required this.regulation,
    required this.branch,
    required this.branchFullName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: theme.colorScheme.primary,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$regulation $branch Curriculum',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  branchFullName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.28,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
