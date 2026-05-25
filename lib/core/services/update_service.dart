import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:device_info_plus/device_info_plus.dart';

import '../models/app_version.dart';

/// Service for handling app version checks and updates
class UpdateService {
  static UpdateService? _instance;
  static UpdateService get instance => _instance ??= UpdateService._();

  UpdateService._();

  final SupabaseClient _client = Supabase.instance.client;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  /// Cache for current app version to avoid repeated package info calls
  String? _cachedCurrentVersion;

  /// Fetch the latest app version from Supabase
  /// Returns the most recent version ordered by created_at descending
  Future<AppVersion?> fetchLatestVersion() async {
    try {
      final response = await _client
          .from('app_versions')
          .select('id, version, apk_url, force_update, changelog, created_at')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) {
        return null;
      }

      return AppVersion.fromMap(response);
    } catch (e) {
      throw UpdateException('Failed to fetch latest version: $e');
    }
  }

  /// Get the current installed app version
  Future<String> getCurrentVersion() async {
    if (_cachedCurrentVersion != null) {
      return _cachedCurrentVersion!;
    }

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _cachedCurrentVersion = packageInfo.version;
      return _cachedCurrentVersion!;
    } catch (e) {
      throw UpdateException('Failed to get current version: $e');
    }
  }

  /// Check if an update is available
  /// Returns UpdateInfo with details about the available update
  Future<UpdateInfo> checkForUpdate() async {
    try {
      final latestVersion = await fetchLatestVersion();
      final currentVersion = await getCurrentVersion();

      if (latestVersion == null) {
        return UpdateInfo(
          hasUpdate: false,
          currentVersion: currentVersion,
          latestVersion: null,
          forceUpdate: false,
          changelog: null,
        );
      }

      final hasUpdate = latestVersion.isNewerThan(currentVersion);

      return UpdateInfo(
        hasUpdate: hasUpdate,
        currentVersion: currentVersion,
        latestVersion: latestVersion.version,
        forceUpdate: latestVersion.forceUpdate,
        changelog: latestVersion.changelog,
        apkUrl: latestVersion.apkUrl,
      );
    } catch (e) {
      throw UpdateException('Failed to check for update: $e');
    }
  }

  /// Get device information for analytics
  Future<DeviceInfo> getDeviceInfo() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        return DeviceInfo(
          platform: 'Android',
          version: androidInfo.version.release,
          model: androidInfo.model,
          manufacturer: androidInfo.manufacturer,
          isPhysicalDevice: androidInfo.isPhysicalDevice,
        );
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return DeviceInfo(
          platform: 'iOS',
          version: iosInfo.systemVersion,
          model: iosInfo.model,
          manufacturer: 'Apple',
          isPhysicalDevice: iosInfo.isPhysicalDevice,
        );
      } else {
        return DeviceInfo(
          platform: Platform.operatingSystem,
          version: 'Unknown',
          model: 'Unknown',
          manufacturer: 'Unknown',
          isPhysicalDevice: false,
        );
      }
    } catch (e) {
      throw UpdateException('Failed to get device info: $e');
    }
  }

  /// Download APK from URL (returns the download path)
  Future<String> downloadApk(String apkUrl) async {
    try {
      // For now, we'll return the URL directly for browser download
      // In a production app, you might want to implement actual download
      return apkUrl;
    } catch (e) {
      throw UpdateException('Failed to download APK: $e');
    }
  }

  /// Clear cached version information
  void clearCache() {
    _cachedCurrentVersion = null;
  }

  /// Check if the app can install updates (Android only)
  Future<bool> canInstallUpdates() async {
    if (Platform.isAndroid) {
      try {
        final androidInfo = await _deviceInfo.androidInfo;
        // Android 8.0+ (API 26+) requires permission to install from unknown sources
        return androidInfo.version.sdkInt >= 26;
      } catch (e) {
        return false;
      }
    }
    return false; // iOS doesn't support APK installation
  }
}

/// Model for update information
class UpdateInfo {
  final bool hasUpdate;
  final String currentVersion;
  final String? latestVersion;
  final bool forceUpdate;
  final String? changelog;
  final String? apkUrl;

  const UpdateInfo({
    required this.hasUpdate,
    required this.currentVersion,
    this.latestVersion,
    required this.forceUpdate,
    this.changelog,
    this.apkUrl,
  });

  @override
  String toString() {
    return 'UpdateInfo(hasUpdate: $hasUpdate, currentVersion: $currentVersion, latestVersion: $latestVersion, forceUpdate: $forceUpdate)';
  }
}

/// Model for device information
class DeviceInfo {
  final String platform;
  final String version;
  final String model;
  final String manufacturer;
  final bool isPhysicalDevice;

  const DeviceInfo({
    required this.platform,
    required this.version,
    required this.model,
    required this.manufacturer,
    required this.isPhysicalDevice,
  });

  @override
  String toString() {
    return 'DeviceInfo(platform: $platform, version: $version, model: $model, manufacturer: $manufacturer, isPhysicalDevice: $isPhysicalDevice)';
  }
}

/// Custom exception for update service errors
class UpdateException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const UpdateException(this.message, {this.code, this.originalError});

  @override
  String toString() {
    return 'UpdateException: $message${code != null ? ' (code: $code)' : ''}';
  }
}
