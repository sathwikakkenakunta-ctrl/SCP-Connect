import 'dart:async';

import 'package:flutter/material.dart';

import 'update_service.dart';
import '../widgets/update_dialog.dart';

/// Service for automatic update checking with lifecycle management
class UpdateChecker {
  static UpdateChecker? _instance;
  static UpdateChecker get instance => _instance ??= UpdateChecker._();

  UpdateChecker._();

  final UpdateService _updateService = UpdateService.instance;
  final List<VoidCallback> _updateCallbacks = [];

  Timer? _checkTimer;
  bool _isInitialized = false;
  bool _isChecking = false;
  DateTime? _lastCheckTime;
  String? _lastCheckedVersion;
  UpdateInfo? _lastUpdateInfo;

  /// Configuration
  static const Duration _checkInterval = Duration(hours: 6);
  static const Duration _networkTimeout = Duration(seconds: 30);

  /// Initialize the update checker
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _isInitialized = true;

      debugPrint('=== UpdateChecker Initializing ===');

      // Get current app version for debugging
      try {
        final currentVersion = await _updateService.getCurrentVersion();
        debugPrint('Current app version: $currentVersion');
      } catch (e) {
        debugPrint('Failed to get current version: $e');
      }

      // Perform initial check
      await checkForUpdates(showDialog: false);

      // Start periodic checks
      _startPeriodicChecks();

      debugPrint('UpdateChecker initialized successfully');
      debugPrint('===============================');
    } catch (e) {
      debugPrint('Failed to initialize UpdateChecker: $e');
    }
  }

  /// Check for updates manually
  Future<void> checkForUpdates({
    bool showDialog = true,
    bool forceCheck = false,
  }) async {
    debugPrint('=== Update Check Started ===');
    debugPrint('Is Checking: $_isChecking');
    debugPrint('Force Check: $forceCheck');
    debugPrint('Show Dialog: $showDialog');
    debugPrint('Last Check Time: $_lastCheckTime');

    // Temporarily removed cooldown/cache logic to always show dialog
    // if (_isChecking && !forceCheck) {
    //   debugPrint('Update check already in progress');
    //   return;
    // }

    // // Check cooldown
    // if (!forceCheck && _lastCheckTime != null) {
    //   final timeSinceLastCheck = DateTime.now().difference(_lastCheckTime!);
    //   debugPrint('Time Since Last Check: $timeSinceLastCheck');
    //   debugPrint('Cooldown Duration: $_checkCooldown');

    //   if (timeSinceLastCheck < _checkCooldown) {
    //     debugPrint('Update check cooldown active');
    //     return;
    //   }
    // }

    _isChecking = true;

    try {
      debugPrint('Checking for app updates...');

      final updateInfo = await _updateService.checkForUpdate().timeout(
        _networkTimeout,
      );

      debugPrint('Update Info Received:');
      debugPrint('  Has Update: ${updateInfo.hasUpdate}');
      debugPrint('  Current Version: ${updateInfo.currentVersion}');
      debugPrint('  Latest Version: ${updateInfo.latestVersion}');
      debugPrint('  Force Update: ${updateInfo.forceUpdate}');

      _lastCheckTime = DateTime.now();
      _lastUpdateInfo = updateInfo;

      // Notify callbacks
      debugPrint('Notifying ${_updateCallbacks.length} callbacks');
      for (final callback in _updateCallbacks) {
        try {
          callback();
          debugPrint('Callback notified successfully');
        } catch (e) {
          debugPrint('Error calling update callback: $e');
        }
      }

      if (updateInfo.hasUpdate) {
        debugPrint('Update available: ${updateInfo.latestVersion}');
        debugPrint('ALWAYS showing dialog when hasUpdate == true');

        // Always show dialog when update is available
        debugPrint('Dialog should be shown - triggering callback');
        // Note: This needs to be called from a widget with context
        // The actual dialog showing will be handled by the UpdateCheckerMixin
      } else {
        debugPrint('App is up to date');
      }
    } catch (e) {
      debugPrint('Failed to check for updates: $e');
      debugPrint('Error details: $e');
      // Don't show error to user for automatic checks
    } finally {
      _isChecking = false;
      debugPrint('=== Update Check Completed ===');
    }
  }

  /// Check for updates when app resumes
  Future<void> checkOnAppResume() async {
    if (!_isInitialized) return;

    // Only check if enough time has passed since last check
    if (_lastCheckTime != null) {
      final timeSinceLastCheck = DateTime.now().difference(_lastCheckTime!);
      if (timeSinceLastCheck < const Duration(minutes: 30)) {
        return;
      }
    }

    await checkForUpdates(showDialog: true);
  }

  /// Check for updates when app starts
  Future<void> checkOnAppStart() async {
    debugPrint('=== checkOnAppStart called ===');
    debugPrint('_isInitialized: $_isInitialized');

    if (!_isInitialized) {
      debugPrint('Initializing update checker...');
      await initialize();
    }

    debugPrint('Calling checkForUpdates with showDialog: true');
    await checkForUpdates(showDialog: true);
  }

  /// Get the last update info
  UpdateInfo? get lastUpdateInfo => _lastUpdateInfo;

  /// Check if currently checking for updates
  bool get isChecking => _isChecking;

  /// Get last check time
  DateTime? get lastCheckTime => _lastCheckTime;

  /// Add callback for update events
  void addUpdateCallback(VoidCallback callback) {
    _updateCallbacks.add(callback);
  }

  /// Remove callback for update events
  void removeUpdateCallback(VoidCallback callback) {
    _updateCallbacks.remove(callback);
  }

  /// Dispose the update checker
  void dispose() {
    _checkTimer?.cancel();
    _checkTimer = null;
    _updateCallbacks.clear();
    _isInitialized = false;
  }

  /// Start periodic update checks
  void _startPeriodicChecks() {
    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(_checkInterval, (_) {
      if (_isInitialized) {
        checkForUpdates(showDialog: false);
      }
    });
  }

  /// Check if the device can install updates
  Future<bool> canInstallUpdates() async {
    try {
      return await _updateService.canInstallUpdates();
    } catch (e) {
      debugPrint('Failed to check install capability: $e');
      return false;
    }
  }

  /// Get device information for debugging
  Future<void> logDeviceInfo() async {
    try {
      final deviceInfo = await _updateService.getDeviceInfo();
      final currentVersion = await _updateService.getCurrentVersion();

      debugPrint('=== Device Info ===');
      debugPrint('Platform: ${deviceInfo.platform}');
      debugPrint('Version: ${deviceInfo.version}');
      debugPrint('Model: ${deviceInfo.model}');
      debugPrint('Manufacturer: ${deviceInfo.manufacturer}');
      debugPrint('Physical Device: ${deviceInfo.isPhysicalDevice}');
      debugPrint('App Version: $currentVersion');
      debugPrint('==================');
    } catch (e) {
      debugPrint('Failed to log device info: $e');
    }
  }

  /// Force refresh the update check (ignoring cooldowns)
  Future<void> forceRefresh() async {
    await checkForUpdates(forceCheck: true, showDialog: true);
  }

  /// Clear cached data
  void clearCache() {
    _lastCheckTime = null;
    _lastCheckedVersion = null;
    _lastUpdateInfo = null;
    _updateService.clearCache();
  }

  /// Get update statistics
  Map<String, dynamic> getStats() {
    return {
      'isInitialized': _isInitialized,
      'isChecking': _isChecking,
      'lastCheckTime': _lastCheckTime?.toIso8601String(),
      'lastCheckedVersion': _lastCheckedVersion,
      'hasUpdate': _lastUpdateInfo?.hasUpdate ?? false,
      'currentVersion': _lastUpdateInfo?.currentVersion,
      'latestVersion': _lastUpdateInfo?.latestVersion,
      'forceUpdate': _lastUpdateInfo?.forceUpdate ?? false,
    };
  }
}

/// Mixin for easy integration with widgets
mixin UpdateCheckerMixin<T extends StatefulWidget> on State<T> {
  final UpdateChecker _updateChecker = UpdateChecker.instance;

  @override
  void initState() {
    super.initState();
    debugPrint('=== UpdateCheckerMixin initState ===');
    debugPrint('Adding update callback');
    _updateChecker.addUpdateCallback(_onUpdateAvailable);

    // Check for updates when widget initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('Calling checkOnAppStart');
      _updateChecker.checkOnAppStart();
    });
  }

  @override
  void dispose() {
    _updateChecker.removeUpdateCallback(_onUpdateAvailable);
    super.dispose();
  }

  /// Called when an update is available
  void _onUpdateAvailable() {
    debugPrint('=== _onUpdateAvailable called ===');
    debugPrint('Widget mounted: $mounted');
    debugPrint(
      'UpdateInfo hasUpdate: ${_updateChecker.lastUpdateInfo?.hasUpdate}',
    );

    if (mounted && _updateChecker.lastUpdateInfo?.hasUpdate == true) {
      debugPrint('Update detected - showing dialog immediately');
      // Add small delay to ensure widget is properly mounted
      Future.delayed(const Duration(milliseconds: 100), () {
        _showUpdateDialog();
      });
    } else {
      debugPrint('No update available');
    }
  }

  /// Show update dialog with context
  Future<void> _showUpdateDialog() async {
    final updateInfo = _updateChecker.lastUpdateInfo;
    if (updateInfo == null) return;

    if (!context.mounted) {
      debugPrint('Context not mounted, cannot show dialog');
      return;
    }

    debugPrint('Showing update dialog');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;

      showUpdateDialog(context, updateInfo: updateInfo).then((_) {
        debugPrint('Dialog opened successfully');
      });
    });
  }

  /// Check for updates manually
  Future<void> checkForUpdates() async {
    await _updateChecker.checkForUpdates(showDialog: true);
  }
}
