import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';

@immutable
class ScreenTimeAppUsage {
  const ScreenTimeAppUsage({
    required this.packageName,
    required this.appName,
    required this.minutes,
  });

  final String packageName;
  final String appName;
  final int minutes;
}

@immutable
class ScreenTimeStatus {
  const ScreenTimeStatus({
    this.hasPermission = false,
    this.enabled = false,
    this.todayKey = '',
    this.todayMinutes = 0,
    this.lateNightMinutes = 0,
    this.screenWakeups = 0,
    this.dailyMinutes = const {},
    this.topApps = const [],
    this.isSyncing = false,
    this.lastSyncedAt,
  });

  final bool hasPermission;
  final bool enabled;
  final String todayKey;
  final int todayMinutes;
  final int lateNightMinutes;
  final int screenWakeups;
  final Map<String, int> dailyMinutes;
  final List<ScreenTimeAppUsage> topApps;
  final bool isSyncing;
  final DateTime? lastSyncedAt;

  bool get isActivelyTracking => hasPermission && enabled;

  ScreenTimeStatus copyWith({
    bool? hasPermission,
    bool? enabled,
    String? todayKey,
    int? todayMinutes,
    int? lateNightMinutes,
    int? screenWakeups,
    Map<String, int>? dailyMinutes,
    List<ScreenTimeAppUsage>? topApps,
    bool? isSyncing,
    DateTime? lastSyncedAt,
  }) {
    return ScreenTimeStatus(
      hasPermission: hasPermission ?? this.hasPermission,
      enabled: enabled ?? this.enabled,
      todayKey: todayKey ?? this.todayKey,
      todayMinutes: todayMinutes ?? this.todayMinutes,
      lateNightMinutes: lateNightMinutes ?? this.lateNightMinutes,
      screenWakeups: screenWakeups ?? this.screenWakeups,
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      topApps: topApps ?? this.topApps,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

/// Platform bridge to Android's 100% offline [UsageStatsManager] screen time
/// reader (`ScreenTimeManager.kt` via `MainActivity`).
class ScreenTimeChannel {
  ScreenTimeChannel({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.daylog.daylog/screen_time';

  final MethodChannel _channel;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<ScreenTimeStatus?> getStatus({int daysBack = 7}) async {
    if (!_isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>('getStatus', daysBack);
      return parseStatusMap(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<ScreenTimeStatus?> setEnabled(bool enabled) async {
    if (!_isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>('setEnabled', enabled);
      return parseStatusMap(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> openUsageAccessSettings() async {
    if (!_isAndroid) return false;
    try {
      return (await _channel.invokeMethod<bool>('openUsageAccessSettings')) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static ScreenTimeStatus? parseStatusMap(dynamic raw) {
    if (raw is! Map) return null;
    final hasPermission = raw['hasPermission'] == true;
    final enabled = raw['enabled'] == true;
    final todayKey = (raw['todayKey'] as String?) ??
        DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    final todayMinutes = (raw['todayMinutes'] as num?)?.toInt() ?? 0;
    final lateNightMinutes = (raw['lateNightMinutes'] as num?)?.toInt() ?? 0;
    final screenWakeups = (raw['screenWakeups'] as num?)?.toInt() ?? 0;

    final dailyMinutes = <String, int>{};
    final rawDaily = raw['dailyMinutes'];
    if (rawDaily is Map) {
      for (final entry in rawDaily.entries) {
        final key = entry.key?.toString();
        final val = (entry.value as num?)?.toInt();
        if (key != null && key.length == 10 && val != null && val > 0) {
          dailyMinutes[key] = val;
        }
      }
    }

    final topApps = <ScreenTimeAppUsage>[];
    final rawTopApps = raw['topApps'];
    if (rawTopApps is List) {
      for (final item in rawTopApps) {
        if (item is! Map) continue;
        final pkg = (item['packageName'] as String?)?.trim() ?? '';
        final name = (item['appName'] as String?)?.trim() ?? pkg;
        final mins = (item['minutes'] as num?)?.toInt() ?? 0;
        if (pkg.isNotEmpty && mins > 0) {
          topApps.add(
            ScreenTimeAppUsage(
              packageName: pkg,
              appName: name,
              minutes: mins,
            ),
          );
        }
      }
    }

    return ScreenTimeStatus(
      hasPermission: hasPermission,
      enabled: enabled,
      todayKey: todayKey,
      todayMinutes: todayMinutes,
      lateNightMinutes: lateNightMinutes,
      screenWakeups: screenWakeups,
      dailyMinutes: Map.unmodifiable(dailyMinutes),
      topApps: List.unmodifiable(topApps),
      lastSyncedAt: DateTime.now(),
    );
  }
}

final screenTimeChannelProvider = Provider<ScreenTimeChannel>((ref) {
  return ScreenTimeChannel();
});

class ScreenTimeNotifier extends StateNotifier<ScreenTimeStatus> {
  ScreenTimeNotifier(
    this._channel,
    this._repository,
    this._prefsNotifier,
    bool initialPrefEnabled,
  ) : super(
          ScreenTimeStatus(
            enabled: initialPrefEnabled,
            todayKey: DaylogDateUtils.toDateKey(DaylogDateUtils.today()),
          ),
        );

  final ScreenTimeChannel _channel;
  final JournalRepository _repository;
  final PreferencesNotifier _prefsNotifier;

  bool _syncInFlight = false;

  /// Reads UsageStatsManager for the past 7 days and saves daily totals
  /// automatically into SQLite [DailyEntries].
  Future<void> refreshAndSync() async {
    if (_syncInFlight || !mounted) return;
    _syncInFlight = true;
    state = state.copyWith(isSyncing: true);
    try {
      final status = await _channel.getStatus(daysBack: 7);
      if (!mounted) return;
      if (status != null) {
        state = status.copyWith(isSyncing: false);
        if (_prefsNotifier.state.screenTimeEnabled != status.enabled) {
          await _prefsNotifier.setScreenTimeEnabled(status.enabled);
        }
        if (status.isActivelyTracking && status.dailyMinutes.isNotEmpty) {
          await _repository.syncDailyScreenTime(status.dailyMinutes);
        }
      } else {
        state = state.copyWith(isSyncing: false);
      }
    } finally {
      _syncInFlight = false;
    }
  }

  /// Toggles automatic screen time sync. Returns `true` if Usage Access
  /// permission is already granted and active, or `false` if the user still
  /// needs to grant Usage Access in Android Settings.
  Future<bool> setTrackingEnabled(bool enabled) async {
    state = state.copyWith(isSyncing: true);
    final updated = await _channel.setEnabled(enabled);
    await _prefsNotifier.setScreenTimeEnabled(enabled);
    if (!mounted) return false;

    final next = (updated ?? state.copyWith(enabled: enabled))
        .copyWith(isSyncing: false);
    state = next;

    if (next.isActivelyTracking && next.dailyMinutes.isNotEmpty) {
      await _repository.syncDailyScreenTime(next.dailyMinutes);
    }
    return next.hasPermission;
  }

  Future<bool> openUsageAccessSettings() => _channel.openUsageAccessSettings();
}

final screenTimeProvider =
    StateNotifierProvider<ScreenTimeNotifier, ScreenTimeStatus>((ref) {
  final channel = ref.watch(screenTimeChannelProvider);
  final repo = ref.watch(journalRepositoryProvider);
  final prefsNotifier = ref.watch(userPreferencesProvider.notifier);
  final initialEnabled = ref.read(userPreferencesProvider).screenTimeEnabled;
  return ScreenTimeNotifier(channel, repo, prefsNotifier, initialEnabled);
});
