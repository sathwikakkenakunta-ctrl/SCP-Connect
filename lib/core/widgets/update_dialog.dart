import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

import '../services/update_service.dart';

/// Global state to prevent multiple update dialogs
bool _isUpdateDialogShowing = false;

/// Beautiful modern update dialog for in-app updates
class UpdateDialog extends StatefulWidget {
  final UpdateInfo updateInfo;
  final VoidCallback? onUpdateLater;
  final VoidCallback? onUpdateNow;
  final bool barrierDismissible;

  const UpdateDialog({
    super.key,
    required this.updateInfo,
    this.onUpdateLater,
    this.onUpdateNow,
    this.barrierDismissible = true,
  });

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog>
    with TickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final AnimationController _slideController;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  bool _isDownloading = false;
  bool _isLaunching = false;
  bool _isHandlingLater = false;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _scaleController, curve: Curves.easeOut));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _slideController.forward();
    _scaleController.forward();
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isForceUpdate = widget.updateInfo.forceUpdate;

    return PopScope(
      canPop: !isForceUpdate && widget.barrierDismissible,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(20),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                        : [const Color(0xFFF8FAFC), const Color(0xFFF1F5F9)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [_buildHeader(), _buildContent(), _buildActions()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade400,
            Colors.blue.shade600,
            Colors.indigo.shade600,
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.system_update_alt_rounded,
              size: 40,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Update Available',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (widget.updateInfo.forceUpdate) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: const Text(
                'Required Update',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildVersionInfo(),
          const SizedBox(height: 20),
          if (widget.updateInfo.changelog != null) _buildChangelog(),
          const SizedBox(height: 20),
          _buildUpdateInfo(),
        ],
      ),
    );
  }

  Widget _buildVersionInfo() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.black.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Version',
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.black54,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.updateInfo.currentVersion,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.blue,
              size: 20,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Latest Version',
                style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.black54,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.updateInfo.latestVersion ?? 'Unknown',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChangelog() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.black.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.new_releases_outlined,
                color: Colors.blue.shade600,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'What\'s New',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.updateInfo.changelog ??
                'Bug fixes and performance improvements',
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black54,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpdateInfo() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.withValues(alpha: 0.1),
            Colors.indigo.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            widget.updateInfo.forceUpdate
                ? Icons.warning_amber_rounded
                : Icons.info_outline_rounded,
            color: widget.updateInfo.forceUpdate
                ? Colors.orange.shade600
                : Colors.blue.shade600,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.updateInfo.forceUpdate
                  ? 'This update is required to continue using the app.'
                  : 'Updating to the latest version is recommended for the best experience.',
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black54,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    final isForceUpdate = widget.updateInfo.forceUpdate;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _isDownloading || _isLaunching
                  ? null
                  : _handleUpdateNow,
              icon: _isDownloading || _isLaunching
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.download_rounded),
              label: Text(
                _isDownloading
                    ? 'Preparing Download...'
                    : _isLaunching
                    ? 'Opening Download...'
                    : 'Update Now',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          if (!isForceUpdate) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: TextButton(
                onPressed: () {
                  debugPrint('=== Later button pressed ===');
                  debugPrint('_isDownloading: $_isDownloading');
                  debugPrint('_isLaunching: $_isLaunching');
                  debugPrint('_isHandlingLater: $_isHandlingLater');

                  if (_isDownloading || _isLaunching || _isHandlingLater) {
                    debugPrint('Button disabled, returning');
                    return;
                  }

                  debugPrint('Button enabled, calling _handleUpdateLater');
                  _handleUpdateLater();
                },
                style: TextButton.styleFrom(
                  foregroundColor: _isHandlingLater
                      ? Theme.of(context).colorScheme.onSurface.withOpacity(0.5)
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Later',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _isHandlingLater
                        ? Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.5)
                        : null,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _handleUpdateNow() async {
    if (widget.updateInfo.apkUrl == null) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      // Haptic feedback
      HapticFeedback.lightImpact();

      // Launch the APK URL in browser
      final uri = Uri.parse(widget.updateInfo.apkUrl!);

      setState(() {
        _isDownloading = false;
        _isLaunching = true;
      });

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);

        // Call the callback if provided
        widget.onUpdateNow?.call();

        // Close dialog after a short delay
        if (!widget.updateInfo.forceUpdate) {
          Future.delayed(const Duration(milliseconds: 1000), () {
            if (mounted) Navigator.of(context).pop();
          });
        }
      } else {
        throw Exception('Could not launch download URL');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _isLaunching = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start download: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleUpdateLater() {
    debugPrint('=== _handleUpdateLater called ===');
    debugPrint('_isHandlingLater before check: $_isHandlingLater');

    if (_isHandlingLater) {
      debugPrint('Already handling later, returning');
      return; // Prevent multiple clicks
    }

    debugPrint('Setting _isHandlingLater to true');
    setState(() {
      _isHandlingLater = true;
    });

    HapticFeedback.lightImpact();
    widget.onUpdateLater?.call();
    Navigator.of(context).pop();
  }
}

/// Show update dialog with proper animations
Future<void> showUpdateDialog(
  BuildContext context, {
  required UpdateInfo updateInfo,
  VoidCallback? onUpdateLater,
  VoidCallback? onUpdateNow,
  bool barrierDismissible = true,
}) {
  debugPrint('=== showUpdateDialog called ===');
  debugPrint('Global _isUpdateDialogShowing: $_isUpdateDialogShowing');
  debugPrint('UpdateInfo hasUpdate: ${updateInfo.hasUpdate}');

  // Temporarily disabled - Prevent multiple dialogs from showing
  // if (_isUpdateDialogShowing) {
  //   debugPrint('Update dialog already showing, skipping');
  //   return Future.value();
  // }

  // debugPrint('Setting _isUpdateDialogShowing to true');
  // _isUpdateDialogShowing = true;

  return showDialog(
    context: context,
    barrierColor: Colors.transparent,
    barrierDismissible: !updateInfo.forceUpdate && barrierDismissible,
    builder: (context) => UpdateDialog(
      updateInfo: updateInfo,
      onUpdateLater: onUpdateLater,
      onUpdateNow: onUpdateNow,
      barrierDismissible: barrierDismissible,
    ),
  ).then((_) {
    // Reset flag when dialog is closed
    _isUpdateDialogShowing = false;
    debugPrint('Update dialog closed, flag reset');
  });
}
