import 'package:flutter/material.dart';

class SemesterTile extends StatefulWidget {
  final String title;
  final Future<void> Function() onView;
  final Future<void> Function() onDownload;
  final double? viewProgress;
  final double? downloadProgress;

  const SemesterTile({
    super.key,
    required this.title,
    required this.onView,
    required this.onDownload,
    this.viewProgress,
    this.downloadProgress,
  });

  @override
  State<SemesterTile> createState() => _SemesterTileState();
}

class _SemesterTileState extends State<SemesterTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  bool _isViewing = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scaleAnimation = Tween<double>(
      begin: 1,
      end: 0.985,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final useStackedButtons = constraints.maxWidth < 380;

              return useStackedButtons
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TitleRow(title: widget.title),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _PlainActionButton(
                                label: _isViewing ? 'Opening' : 'View',
                                icon: Icons.visibility_rounded,
                                progress: widget.viewProgress,
                                backgroundColor: theme.colorScheme.primary,
                                onTap: _isViewing || _isDownloading
                                    ? null
                                    : _handleView,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _downloadButton(theme.colorScheme.tertiary),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: _TitleRow(title: widget.title)),
                        const SizedBox(width: 14),
                        SizedBox(
                          width: 90,
                          child: _PlainActionButton(
                            label: _isViewing ? 'Opening' : 'View',
                            icon: Icons.visibility_rounded,
                            progress: widget.viewProgress,
                            backgroundColor: theme.colorScheme.primary,
                            onTap: _isViewing || _isDownloading
                                ? null
                                : _handleView,
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 110,
                          child: _downloadButton(theme.colorScheme.tertiary),
                        ),
                      ],
                    );
            },
          ),
        ),
      ),
    );
  }

  Widget _downloadButton(Color backgroundColor) {
    return _PlainActionButton(
      label: _isDownloading ? 'Saving' : 'Download',
      icon: _isDownloading ? Icons.downloading_rounded : Icons.download_rounded,
      progress: widget.downloadProgress,
      backgroundColor: backgroundColor,
      onTap: _isViewing || _isDownloading ? null : _handleDownload,
    );
  }

  Future<void> _handleView() async {
    setState(() => _isViewing = true);
    try {
      await widget.onView();
    } finally {
      if (mounted) {
        setState(() => _isViewing = false);
      }
    }
  }

  Future<void> _handleDownload() async {
    setState(() => _isDownloading = true);
    try {
      await widget.onDownload();
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }
}

class _TitleRow extends StatelessWidget {
  final String title;

  const _TitleRow({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.15),
                theme.colorScheme.secondary.withValues(alpha: 0.10),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.auto_stories_rounded,
            color: theme.colorScheme.primary,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlainActionButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final double? progress;
  final VoidCallback? onTap;

  const _PlainActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.progress,
    required this.onTap,
  });

  @override
  State<_PlainActionButton> createState() => _PlainActionButtonState();
}

class _PlainActionButtonState extends State<_PlainActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1,
      end: 0.94,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onTap != null;
    final progress = widget.progress;
    final theme = Theme.of(context);

    return GestureDetector(
      onTapDown: isEnabled ? (_) => _controller.forward() : null,
      onTapUp: isEnabled
          ? (_) {
              _controller.reverse();
              widget.onTap?.call();
            }
          : null,
      onTapCancel: isEnabled ? () => _controller.reverse() : null,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedOpacity(
          opacity: isEnabled ? 1 : 0.74,
          duration: const Duration(milliseconds: 160),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    widget.backgroundColor.withValues(alpha: 0.95),
                    widget.backgroundColor.withValues(alpha: 0.78),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: widget.backgroundColor.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (progress != null && progress < 1)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: progress.clamp(0, 1).toDouble(),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onPrimary.withValues(
                              alpha: 0.16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (progress != null && progress < 1)
                        SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      else
                        Icon(
                          widget.icon,
                          color: theme.colorScheme.onPrimary,
                          size: 15,
                        ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.colorScheme.onPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
