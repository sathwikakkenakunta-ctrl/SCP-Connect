import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';

class AttendancePortalScreen extends StatefulWidget {
  const AttendancePortalScreen({super.key});

  @override
  State<AttendancePortalScreen> createState() => _AttendancePortalScreenState();
}

class _AttendancePortalScreenState extends State<AttendancePortalScreen>
    with SingleTickerProviderStateMixin {
  static final WebUri _attendanceUri = WebUri(
    'https://www.sbtet.telangana.gov.in/index.html#!/index/StudentAttendance',
  );

  static const Set<String> _trustedHosts = {
    'www.sbtet.telangana.gov.in',
    'sbtet.telangana.gov.in',
  };

  static const String _desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

  final GlobalKey _webViewKey = GlobalKey();

  InAppWebViewController? _controller;
  PullToRefreshController? _pullToRefreshController;
  late final AnimationController _shimmerController;

  double _progress = 0;
  bool _hasError = false;
  bool _canGoBack = false;
  bool _isDesktopView = false;
  String _statusText = 'Preparing secure attendance portal';
  Uri? _currentUri;

  InAppWebViewSettings _buildSettings() {
    return InAppWebViewSettings(
      javaScriptEnabled: true,
      javaScriptCanOpenWindowsAutomatically: false,
      supportMultipleWindows: false,
      useShouldOverrideUrlLoading: true,
      useOnDownloadStart: false,
      mediaPlaybackRequiresUserGesture: false,
      allowsInlineMediaPlayback: true,
      supportZoom: true,
      builtInZoomControls: true,
      displayZoomControls: false,
      useWideViewPort: true,
      loadWithOverviewMode: true,
      initialScale: _isDesktopView ? 70 : 1,
      preferredContentMode: _isDesktopView
          ? UserPreferredContentMode.DESKTOP
          : UserPreferredContentMode.MOBILE,
      userAgent: _isDesktopView ? _desktopUserAgent : '',
      cacheEnabled: true,
      cacheMode: CacheMode.LOAD_DEFAULT,
      domStorageEnabled: true,
      databaseEnabled: true,
      thirdPartyCookiesEnabled: true,
      safeBrowsingEnabled: true,
      mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
      transparentBackground: true,
      verticalScrollBarEnabled: false,
      horizontalScrollBarEnabled: false,
      disableContextMenu: true,
      hardwareAcceleration: true,
    );
  }

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _pullToRefreshController =
        kIsWeb ||
            ![
              TargetPlatform.android,
              TargetPlatform.iOS,
            ].contains(defaultTargetPlatform)
        ? null
        : PullToRefreshController(
            settings: PullToRefreshSettings(
              color: const Color(0xFF16A3B8),
              backgroundColor: Colors.white,
            ),
            onRefresh: _reload,
          );
  }

  @override
  void dispose() {
    _pullToRefreshController?.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  Future<void> _handleBackNavigation() async {
    final controller = _controller;
    if (controller != null && await controller.canGoBack()) {
      await controller.goBack();
      await _syncNavigationState();
      return;
    }

    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _reload() async {
    final controller = _controller;
    if (controller == null) {
      return;
    }

    setState(() {
      _hasError = false;
      _statusText = 'Refreshing attendance records';
    });

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final url = await controller.getUrl();
      await controller.loadUrl(urlRequest: URLRequest(url: url));
    } else {
      await controller.reload();
    }
  }

  Future<void> _retry() async {
    setState(() {
      _progress = 0;
      _hasError = false;
      _statusText = 'Reconnecting to attendance portal';
    });

    await _controller?.loadUrl(urlRequest: URLRequest(url: _attendanceUri));
  }

  Future<void> _toggleDesktopView() async {
    final controller = _controller;
    final nextMode = !_isDesktopView;

    setState(() {
      _isDesktopView = nextMode;
      _progress = 0;
      _hasError = false;
      _statusText = nextMode
          ? 'Switching to desktop portal view'
          : 'Switching to mobile portal view';
    });

    if (controller == null) {
      return;
    }

    await controller.setSettings(settings: _buildSettings());
    await controller.reload();
  }

  Future<void> _openExternalBrowser() async {
    final uri = _currentUri ?? Uri.parse(_attendanceUri.toString());
    if (!_isTrustedUri(uri)) {
      _showMessage('Blocked untrusted attendance URL.');
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      _showMessage('Unable to open browser.');
    }
  }

  bool _isTrustedUri(Uri? uri) {
    if (uri == null) {
      return false;
    }

    return (uri.scheme == 'https' || uri.scheme == 'http') &&
        _trustedHosts.contains(uri.host);
  }

  Future<NavigationActionPolicy> _guardNavigation(
    NavigationAction navigationAction,
  ) async {
    final uri = navigationAction.request.url;
    if (uri == null) {
      return NavigationActionPolicy.CANCEL;
    }

    final parsedUri = Uri.tryParse(uri.toString());
    if (navigationAction.isForMainFrame && !_isTrustedUri(parsedUri)) {
      _showMessage('Blocked an untrusted link.');
      return NavigationActionPolicy.CANCEL;
    }

    return NavigationActionPolicy.ALLOW;
  }

  Future<void> _optimizePageLayout(InAppWebViewController controller) async {
    final viewportContent = _isDesktopView
        ? 'width=1280, initial-scale=0.75, maximum-scale=3.0, user-scalable=yes, viewport-fit=cover'
        : 'width=device-width, initial-scale=1.0, maximum-scale=3.0, user-scalable=yes, viewport-fit=cover';
    final minWidth = _isDesktopView ? '1180px' : '0';

    await controller.evaluateJavascript(
      source:
          '''
        (function() {
          var viewport = document.querySelector('meta[name="viewport"]');
          if (!viewport) {
            viewport = document.createElement('meta');
            viewport.name = 'viewport';
            document.head.appendChild(viewport);
          }
          viewport.content = '$viewportContent';

          var style = document.getElementById('scp-attendance-webview-fit');
          if (!style) {
            style = document.createElement('style');
            style.id = 'scp-attendance-webview-fit';
            document.head.appendChild(style);
          }
          style.innerHTML = [
            'html, body {',
            '  width: 100% !important;',
            '  min-width: $minWidth !important;',
            '  overflow-x: auto !important;',
            '  -webkit-text-size-adjust: 100% !important;',
            '  scroll-behavior: smooth !important;',
            '}',
            'body {',
            '  margin: 0 !important;',
            '  touch-action: pan-x pan-y pinch-zoom !important;',
            '}',
            'table, iframe, img, video {',
            '  max-width: 100% !important;',
            '}',
            'input, select, textarea, button {',
            '  font-size: 16px !important;',
            '}'
          ].join('');
        })();
      ''',
    );
  }

  Future<void> _syncNavigationState() async {
    final controller = _controller;
    if (controller == null || !mounted) {
      return;
    }

    final canGoBack = await controller.canGoBack();
    final url = await controller.getUrl();

    if (!mounted) {
      return;
    }

    setState(() {
      _canGoBack = canGoBack;
      _currentUri = Uri.tryParse(url?.toString() ?? _attendanceUri.toString());
    });
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final showLoading = !_hasError && _progress < 1;

    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFEFF7FA),
        body: SafeArea(
          bottom: false,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFEAF8FA),
                  Color(0xFFF8FBFF),
                  Color(0xFFEFF7F2),
                ],
              ),
            ),
            child: Column(
              children: [
                _AttendanceAppBar(
                  canGoBack: _canGoBack,
                  isDesktopView: _isDesktopView,
                  onBack: _handleBackNavigation,
                  onRefresh: _reload,
                  onToggleDesktopView: _toggleDesktopView,
                  onOpenExternal: _openExternalBrowser,
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  height: showLoading ? 3 : 0,
                  alignment: Alignment.centerLeft,
                  child: LinearProgressIndicator(
                    value: _progress == 0 ? null : _progress,
                    backgroundColor: Colors.white.withValues(alpha: 0.35),
                    color: const Color(0xFF0A9EAD),
                    minHeight: 3,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.82),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: InAppWebView(
                              key: _webViewKey,
                              initialUrlRequest: URLRequest(
                                url: _attendanceUri,
                                cachePolicy: URLRequestCachePolicy
                                    .USE_PROTOCOL_CACHE_POLICY,
                              ),
                              initialSettings: _buildSettings(),
                              pullToRefreshController: _pullToRefreshController,
                              onWebViewCreated: (controller) {
                                _controller = controller;
                              },
                              onCreateWindow: (_, _) async {
                                _showMessage('Popup window blocked.');
                                return false;
                              },
                              shouldOverrideUrlLoading: (_, navigationAction) =>
                                  _guardNavigation(navigationAction),
                              onLoadStart: (_, url) {
                                setState(() {
                                  _hasError = false;
                                  _statusText = 'Loading secure portal';
                                  _currentUri = Uri.tryParse(
                                    url?.toString() ??
                                        _attendanceUri.toString(),
                                  );
                                });
                              },
                              onLoadStop: (controller, url) async {
                                await _pullToRefreshController?.endRefreshing();
                                if (mounted) {
                                  setState(() {
                                    _progress = 1;
                                    _hasError = false;
                                    _statusText = 'Attendance portal ready';
                                    _currentUri = Uri.tryParse(
                                      url?.toString() ??
                                          _attendanceUri.toString(),
                                    );
                                  });
                                }
                                unawaited(_optimizePageLayout(controller));
                                await _syncNavigationState();
                              },
                              onReceivedError: (_, request, error) async {
                                if (request.isForMainFrame != true) {
                                  return;
                                }

                                await _pullToRefreshController?.endRefreshing();
                                setState(() {
                                  _hasError = true;
                                  _statusText = error.description;
                                });
                                await _syncNavigationState();
                              },
                              onReceivedHttpError:
                                  (_, request, errorResponse) async {
                                    if (request.isForMainFrame != true) {
                                      return;
                                    }

                                    await _pullToRefreshController
                                        ?.endRefreshing();
                                    setState(() {
                                      _hasError = true;
                                      _statusText =
                                          'Server responded with ${errorResponse.statusCode}.';
                                    });
                                    await _syncNavigationState();
                                  },
                              onProgressChanged: (_, progress) async {
                                final newProgress = progress / 100;
                                if ((_progress - newProgress).abs() < 0.01) {
                                  if (progress == 100) {
                                    await _pullToRefreshController
                                        ?.endRefreshing();
                                  }
                                  return;
                                }

                                if (mounted) {
                                  setState(() {
                                    _progress = newProgress;
                                  });
                                }

                                if (progress == 100) {
                                  await _pullToRefreshController
                                      ?.endRefreshing();
                                }
                              },
                              onUpdateVisitedHistory: (_, url, isReload) async {
                                await _syncNavigationState();
                              },
                            ),
                          ),
                          Positioned.fill(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              child: _hasError
                                  ? _AttendanceErrorState(
                                      key: const ValueKey('attendance-error'),
                                      message: _statusText,
                                      onRetry: _retry,
                                      onOpenExternal: _openExternalBrowser,
                                    )
                                  : showLoading
                                  ? _GlassLoadingOverlay(
                                      key: const ValueKey('attendance-loading'),
                                      progress: _progress,
                                      statusText: _statusText,
                                      shimmer: _shimmerController,
                                    )
                                  : const SizedBox.shrink(
                                      key: ValueKey('attendance-ready'),
                                    ),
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
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: 'Refresh attendance',
          onPressed: _reload,
          backgroundColor: const Color(0xFF102E36),
          foregroundColor: Colors.white,
          elevation: 10,
          child: const Icon(Icons.refresh_rounded),
        ),
      ),
    );
  }
}

class _AttendanceAppBar extends StatelessWidget {
  final bool canGoBack;
  final bool isDesktopView;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final VoidCallback onToggleDesktopView;
  final VoidCallback onOpenExternal;

  const _AttendanceAppBar({
    required this.canGoBack,
    required this.isDesktopView,
    required this.onBack,
    required this.onRefresh,
    required this.onToggleDesktopView,
    required this.onOpenExternal,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        children: [
          _CircleIconButton(
            tooltip: canGoBack ? 'Web back' : 'Back',
            icon: Icons.arrow_back_rounded,
            onPressed: onBack,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Attendance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF17343B),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF18A67E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Flexible(
                      child: Text(
                        'SBTET Telangana secure portal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF5B747B),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _CircleIconButton(
            tooltip: 'Refresh',
            icon: Icons.refresh_rounded,
            onPressed: onRefresh,
          ),
          const SizedBox(width: 8),
          _CircleIconButton(
            tooltip: isDesktopView ? 'Mobile view' : 'Desktop view',
            icon: isDesktopView
                ? Icons.phone_android_rounded
                : Icons.desktop_windows_rounded,
            onPressed: onToggleDesktopView,
            isActive: isDesktopView,
          ),
          const SizedBox(width: 8),
          _CircleIconButton(
            tooltip: 'Open in browser',
            icon: Icons.open_in_browser_rounded,
            onPressed: onOpenExternal,
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isActive;

  const _CircleIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? const Color(0xFF102E36)
          : Colors.white.withValues(alpha: 0.72),
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              color: isActive ? Colors.white : const Color(0xFF17343B),
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  final double widthFactor;
  final Alignment alignment;

  const _SkeletonBar({required this.widthFactor, required this.alignment});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 16,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [Color(0xFFE4F1F3), Colors.white, Color(0xFFE4F1F3)],
            stops: [
              (alignment.x + 1) / 2 - 0.28,
              (alignment.x + 1) / 2,
              (alignment.x + 1) / 2 + 0.28,
            ].map((stop) => stop.clamp(0.0, 1.0)).toList(),
          ),
        ),
      ),
    );
  }
}

class _AttendanceErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onOpenExternal;

  const _AttendanceErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onOpenExternal,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF6FBFC).withValues(alpha: 0.98),
      ),
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFF0E8),
                border: Border.all(color: const Color(0xFFFFCFB8)),
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                color: Color(0xFFD65F2C),
                size: 38,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Attendance portal is unreachable',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF17343B),
                fontSize: 21,
                fontWeight: FontWeight.w900,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message.isEmpty
                  ? 'Check your connection and try again.'
                  : message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF638087),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF102E36),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onOpenExternal,
                    icon: const Icon(Icons.open_in_browser_rounded),
                    label: const Text('Browser'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF17343B),
                      side: const BorderSide(color: Color(0xFFBDD4D9)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  final Animation<double> shimmer;

  const _LoadingSkeleton({required this.shimmer});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shimmer,
      builder: (context, _) {
        final alignment = Alignment.lerp(
          Alignment.centerLeft,
          Alignment.centerRight,
          shimmer.value,
        )!;
        return Column(
          children: [
            _SkeletonBar(widthFactor: 0.86, alignment: alignment),
            const SizedBox(height: 12),
            _SkeletonBar(widthFactor: 1, alignment: alignment),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SkeletonBar(widthFactor: 1, alignment: alignment),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SkeletonBar(widthFactor: 1, alignment: alignment),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _SkeletonBar(widthFactor: 0.72, alignment: alignment),
          ],
        );
      },
    );
  }
}

class _GlassLoadingOverlay extends StatelessWidget {
  final double progress;
  final String statusText;
  final Animation<double> shimmer;

  const _GlassLoadingOverlay({
    super.key,
    required this.progress,
    required this.statusText,
    required this.shimmer,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.58),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.72),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF0A9EAD,
                          ).withValues(alpha: 0.16),
                          blurRadius: 34,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(
                            value: progress == 0 ? null : progress,
                            strokeWidth: 4,
                            color: const Color(0xFF0A9EAD),
                            backgroundColor: const Color(0xFFE1F1F3),
                          ),
                        ),
                        const Icon(
                          Icons.verified_user_outlined,
                          color: Color(0xFF17343B),
                          size: 23,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    statusText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF17343B),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${(progress.clamp(0.0, 1.0) * 100).round()}% loaded',
                    style: const TextStyle(
                      color: Color(0xFF638087),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _LoadingSkeleton(shimmer: shimmer),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
