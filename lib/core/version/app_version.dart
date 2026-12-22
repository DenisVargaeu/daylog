import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../features/settings/data/backup_service.dart';

/// Centralized semantic versioning metadata for Daylog.
///
/// The canonical version lives in `pubspec.yaml` (`version: 1.0.0+1`) and is
/// loaded at runtime via [PackageInfo.fromPlatform], falling back cleanly to
/// compile-time defaults in headless/unit test environments.
@immutable
class AppVersionInfo {
  const AppVersionInfo({
    required this.appName,
    required this.version,
    required this.buildNumber,
    required this.packageName,
    required this.databaseSchemaVersion,
    required this.exportFormatVersion,
  });

  static const String fallbackVersion = '2.17.0';
  static const String fallbackBuildNumber = '34';
  static const int currentDatabaseSchemaVersion = 6;

  static const AppVersionInfo fallback = AppVersionInfo(
    appName: 'Daylog',
    version: fallbackVersion,
    buildNumber: fallbackBuildNumber,
    packageName: 'com.daylog.daylog',
    databaseSchemaVersion: currentDatabaseSchemaVersion,
    exportFormatVersion: BackupService.currentExportVersion,
  );

  final String appName;
  final String version;
  final String buildNumber;
  final String packageName;
  final int databaseSchemaVersion;
  final int exportFormatVersion;

  /// Clean semantic version string, e.g. `1.0.0`.
  String get displayVersion => version;

  /// Version with build number, e.g. `1.0.0 (Build 1)`.
  String get fullVersion =>
      buildNumber.isEmpty ? version : '$version (Build $buildNumber)';

  /// Tag-style identifier, e.g. `v1.0.0+1`.
  String get semanticTag =>
      buildNumber.isEmpty ? 'v$version' : 'v$version+$buildNumber';

  /// Copyable diagnostic summary for bug reports and support.
  String get diagnosticSummary =>
      '$appName $semanticTag · DB schema v$databaseSchemaVersion · Export v$exportFormatVersion';
}

/// Loads runtime version metadata from the platform package manifest.
final appVersionProvider = FutureProvider<AppVersionInfo>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    final version = info.version.trim().isEmpty
        ? AppVersionInfo.fallbackVersion
        : info.version.trim();
    final buildNumber = info.buildNumber.trim().isEmpty
        ? AppVersionInfo.fallbackBuildNumber
        : info.buildNumber.trim();
    return AppVersionInfo(
      appName: info.appName.trim().isEmpty ? 'Daylog' : info.appName.trim(),
      version: version,
      buildNumber: buildNumber,
      packageName: info.packageName.trim().isEmpty
          ? 'com.daylog.daylog'
          : info.packageName.trim(),
      databaseSchemaVersion: AppVersionInfo.currentDatabaseSchemaVersion,
      exportFormatVersion: BackupService.currentExportVersion,
    );
  } catch (_) {
    return AppVersionInfo.fallback;
  }
});
