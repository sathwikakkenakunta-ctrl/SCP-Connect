import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/gemini_service.dart';
import 'widgets/analytics_widgets.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  static const String _resultUrl =
      'https://www.sbtet.telangana.gov.in/index.html#!/index/StudentConsolidated';

  late final PullToRefreshController _pullToRefreshController;
  late final AnimationController _entryController;
  final GeminiService _geminiService = GeminiService();

  InAppWebViewController? _webViewController;
  Timer? _analysisTimer;
  StudentAnalytics? _analytics;
  String? _analysisError;
  String? _webError;
  String? _lastAnalyzedSignature;
  double _progress = 0;
  bool _isWebLoading = true;
  bool _isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _pullToRefreshController = PullToRefreshController(
      settings: PullToRefreshSettings(color: const Color(0xFF68D8FF)),
      onRefresh: () async {
        await _webViewController?.reload();
      },
    );
  }

  @override
  void dispose() {
    _analysisTimer?.cancel();
    _pullToRefreshController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  Future<void> _refreshPage() async {
    setState(() {
      _webError = null;
      _analysisError = null;
      _isWebLoading = true;
    });
    await _webViewController?.reload();
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(_resultUrl);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open results in browser.')),
      );
    }
  }

  Future<void> _extractAndAnalyze({bool force = false}) async {
    final controller = _webViewController;
    if (controller == null || _isAnalyzing) {
      return;
    }

    try {
      final result = await controller.evaluateJavascript(
        source: '''
(() => {
  const bodyText = document.body ? document.body.innerText : '';
  const htmlText = document.documentElement ? document.documentElement.outerText : '';
  return (bodyText || htmlText || '')
    .replace(/[\\t ]+/g, ' ')
    .replace(/\\n{3,}/g, '\\n\\n')
    .trim();
})();
''',
      );
      final resultData = (result ?? '').toString().trim();
      if (!_looksLikeStudentResult(resultData)) {
        if (force && mounted) {
          setState(() {
            _analysisError =
                'Open your result on the SBTET page first, then tap Analyze Page.';
          });
        }
        return;
      }

      final signature = '${resultData.length}:${resultData.hashCode}';
      if (!force && signature == _lastAnalyzedSignature) {
        return;
      }

      setState(() {
        _isAnalyzing = true;
        _analysisError = null;
        _lastAnalyzedSignature = signature;
      });

      final analysisText = await _geminiService.analyzeStudentResult(
        resultData,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _analytics = StudentAnalytics.fromGeminiText(analysisText);
        _isAnalyzing = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isAnalyzing = false;
        _analysisError = error.toString();
      });
    }
  }

  bool _looksLikeStudentResult(String text) {
    if (text.length < 120) {
      return false;
    }
    final lower = text.toLowerCase();
    final resultSignals = [
      'pin',
      'subject',
      'marks',
      'grade',
      'pass',
      'fail',
      'sgpa',
      'cgpa',
      'credits',
      'result',
    ];
    final matches = resultSignals.where(lower.contains).length;
    return matches >= 4;
  }

  void _scheduleAnalysis() {
    _analysisTimer?.cancel();
    _analysisTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) {
        _extractAndAnalyze();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final isKeyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: const Color(0xFF08111F),
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const _FuturisticBackground(),
          SafeArea(
            child: FadeTransition(
              opacity: CurvedAnimation(
                parent: _entryController,
                curve: Curves.easeOutCubic,
              ),
              child: Column(
                children: [
                  _AnalyticsHeader(
                    onRefresh: _refreshPage,
                    onAnalyze: () => _extractAndAnalyze(force: true),
                    onOpenInBrowser: _openInBrowser,
                    isAnalyzing: _isAnalyzing,
                  ),
                  if (_progress < 1)
                    LinearProgressIndicator(
                      value: _progress.clamp(0.0, 1.0).toDouble(),
                      minHeight: 3,
                      color: const Color(0xFF68D8FF),
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final webHeight = _analytics == null
                            ? constraints.maxHeight
                            : constraints.maxHeight * 0.43;
                        return Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              height: webHeight
                                  .clamp(
                                    constraints.maxHeight * 0.38,
                                    constraints.maxHeight,
                                  )
                                  .toDouble(),
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                              child: RepaintBoundary(
                                child: _buildWebViewPanel(),
                              ),
                            ),
                            if (_analytics != null)
                              Expanded(
                                child: AnalyticsDashboard(
                                  analytics: _analytics!,
                                  onBack: () {
                                    setState(() {
                                      _analytics = null;
                                      _analysisError = null;
                                    });
                                  },
                                  onAnalyzeAgain: () =>
                                      _extractAndAnalyze(force: true),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isWebLoading && !isKeyboardVisible)
            Positioned.fill(
              top: topInset + 84,
              child: IgnorePointer(
                child: Container(
                  color: const Color(0xFF08111F).withValues(alpha: 0.16),
                  alignment: Alignment.center,
                  child: const Padding(
                    padding: EdgeInsets.all(24),
                    child: AnalyticsLoadingPanel(
                      message: 'Loading TSSBTET results portal',
                    ),
                  ),
                ),
              ),
            ),
          if (_isAnalyzing)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.42),
                alignment: Alignment.center,
                child: const Padding(
                  padding: EdgeInsets.all(24),
                  child: AnalyticsLoadingPanel(
                    message: 'Gemini is analyzing your academic result',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWebViewPanel() {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Stack(
          children: [
            InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(_resultUrl)),
              pullToRefreshController: _pullToRefreshController,
              initialSettings: InAppWebViewSettings(
                cacheEnabled: true,
                javaScriptEnabled: true,
                transparentBackground: false,
                useShouldOverrideUrlLoading: true,
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                supportZoom: true,
                verticalScrollBarEnabled: false,
                horizontalScrollBarEnabled: false,
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              onProgressChanged: (controller, progress) {
                if (!mounted) {
                  return;
                }
                final nextProgress = progress / 100;
                if (progress < 100 && (nextProgress - _progress).abs() < 0.04) {
                  return;
                }
                setState(() {
                  _progress = nextProgress;
                });
              },
              onLoadStart: (controller, url) {
                if (!mounted) {
                  return;
                }
                setState(() {
                  _isWebLoading = true;
                  _webError = null;
                });
              },
              onLoadStop: (controller, url) async {
                await _pullToRefreshController.endRefreshing();
                if (!mounted) {
                  return;
                }
                setState(() {
                  _isWebLoading = false;
                  _progress = 1;
                });
                _scheduleAnalysis();
              },
              onReceivedError: (controller, request, error) async {
                await _pullToRefreshController.endRefreshing();
                if (request.isForMainFrame == false || !mounted) {
                  return;
                }
                setState(() {
                  _isWebLoading = false;
                  _webError =
                      'Unable to load SBTET results. Check internet and retry.';
                });
              },
              shouldOverrideUrlLoading: (controller, navigationAction) async {
                return NavigationActionPolicy.ALLOW;
              },
            ),
            if (_webError != null)
              Positioned.fill(
                child: Container(
                  color: theme.colorScheme.surface,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(18),
                  child: AnalyticsErrorPanel(
                    message: _webError!,
                    onRetry: _refreshPage,
                  ),
                ),
              ),
            if (_analysisError != null && !_isAnalyzing)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: AnalyticsErrorPanel(
                  message: _analysisError!,
                  onRetry: () => _extractAndAnalyze(force: true),
                ),
              ),
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isWebLoading
                            ? Icons.sync
                            : Icons.verified_user_outlined,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isWebLoading ? 'Loading' : 'Secure',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsHeader extends StatelessWidget {
  const _AnalyticsHeader({
    required this.onRefresh,
    required this.onAnalyze,
    required this.onOpenInBrowser,
    required this.isAnalyzing,
  });

  final VoidCallback onRefresh;
  final VoidCallback onAnalyze;
  final VoidCallback onOpenInBrowser;
  final bool isAnalyzing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
            style: IconButton.styleFrom(
              backgroundColor: theme.colorScheme.surface,
              foregroundColor: theme.colorScheme.onSurface,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Analytics',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'TSSBTET consolidated result intelligence',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            style: IconButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Analyze page',
            onPressed: isAnalyzing ? null : onAnalyze,
            icon: const Icon(Icons.auto_awesome),
            style: IconButton.styleFrom(
              backgroundColor: isAnalyzing
                  ? theme.colorScheme.surfaceContainerHighest
                  : theme.colorScheme.primary,
              foregroundColor: isAnalyzing
                  ? theme.colorScheme.onSurfaceVariant
                  : Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: 'Open in browser',
            onPressed: onOpenInBrowser,
            icon: const Icon(Icons.open_in_browser),
            style: IconButton.styleFrom(
              side: BorderSide(color: theme.colorScheme.outline),
              foregroundColor: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _FuturisticBackground extends StatelessWidget {
  const _FuturisticBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF08111F),
                Color(0xFF102136),
                Color(0xFF171423),
                Color(0xFF061B18),
              ],
            ),
          ),
          child: CustomPaint(painter: _GridPainter()),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    const gap = 34.0;

    for (double x = 0; x <= size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final accent = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF68D8FF), Color(0xFF32E6A1)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: 0.14);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.08, size.height * 0.18)
        ..quadraticBezierTo(
          size.width * 0.50,
          size.height * 0.08,
          size.width * 0.92,
          size.height * 0.22,
        ),
      accent,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.15, size.height * 0.84)
        ..quadraticBezierTo(
          size.width * 0.48,
          size.height * 0.72,
          size.width * 0.88,
          size.height * 0.78,
        ),
      accent,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
