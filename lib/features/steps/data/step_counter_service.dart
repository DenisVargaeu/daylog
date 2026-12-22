import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';

enum StepEnableOutcome {
  enabled,
  permissionDenied,
  sensorUnavailable,
}

@immutable
class StepCounterStatus {
  const StepCounterStatus({
    this.sensorAvailable = true,
    this.hasPermission = false,
    this.enabled = false,
    this.todayKey = '',
    this.todaySteps = 0,
    this.dailySteps = const {},
    this.isLoading = false,
    this.isSyncing = false,
    this.lastSyncedAt,
  });

  final bool sensorAvailable;
  final bool hasPermission;
  final bool enabled;
  final String todayKey;
  final int todaySteps;
  final Map<String, int> dailySteps;
  final bool isLoading;
  final bool isSyncing;
  final DateTime? lastSyncedAt;

  bool get isActivelyTracking => sensorAvailable && hasPermission && enabled;

  StepCounterStatus copyWith({
    bool? sensorAvailable,
    bool? hasPermission,
    bool? enabled,
    String? todayKey,
    int? todaySteps,
    Map<String, int>? dailySteps,
    bool? isLoading,
    bool? isSyncing,
    DateTime? lastSyncedAt,
  }) {
    return StepCounterStatus(
      sensorAvailable: sensorAvailable ?? this.sensorAvailable,
      hasPermission: hasPermission ?? this.hasPermission,
      enabled: enabled ?? this.enabled,
      todayKey: todayKey ?? this.todayKey,
      todaySteps: todaySteps ?? this.todaySteps,
      dailySteps: dailySteps ?? this.dailySteps,
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

/// Platform bridge to Android's 100% offline hardware step counter
/// (`Sensor.TYPE_STEP_COUNTER` via `MainActivity` & `StepCounterManager`).
class StepCounterChannel {
  StepCounterChannel({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.daylog.daylog/steps';

  final MethodChannel _channel;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void setOnStepsUpdated(void Function(StepCounterStatus status)? handler) {
    if (!_isAndroid) return;
    if (handler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onStepsUpdated') {
        final parsed = parseStatusMap(call.arguments);
        if (parsed != null) {
          handler(parsed);
        }
      }
    });
  }

  Future<StepCounterStatus?> getStatus() async {
    if (!_isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>('getStatus');
      return parseStatusMap(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<StepCounterStatus?> syncNow() async {
    if (!_isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>('syncNow');
      return parseStatusMap(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<StepCounterStatus?> setEnabled(bool enabled) async {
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

  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    try {
      return (await _channel.invokeMethod<bool>('requestPermission')) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> openAppSettings() async {
    if (!_isAndroid) return false;
    try {
      return (await _channel.invokeMethod<bool>('openAppSettings')) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static StepCounterStatus? parseStatusMap(dynamic raw) {
    if (raw is! Map) return null;
    final sensorAvailable = raw['sensorAvailable'] == true;
    final hasPermission = raw['hasPermission'] == true;
    final enabled = raw['enabled'] == true;
    final todayKey = (raw['todayKey'] as String?) ??
        DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    final todaySteps = (raw['todaySteps'] as num?)?.toInt() ?? 0;

    final dailySteps = <String, int>{};
    final rawDaily = raw['dailySteps'];
    if (rawDaily is Map) {
      for (final entry in rawDaily.entries) {
        final key = entry.key?.toString();
        final val = (entry.value as num?)?.toInt();
        if (key != null && key.length == 10 && val != null && val > 0) {
          dailySteps[key] = val;
        }
      }
    }

    return StepCounterStatus(
      sensorAvailable: sensorAvailable,
      hasPermission: hasPermission,
      enabled: enabled,
      todayKey: todayKey,
      todaySteps: todaySteps,
      dailySteps: Map.unmodifiable(dailySteps),
      lastSyncedAt: DateTime.now(),
    );
  }
}

final stepCounterChannelProvider = Provider<StepCounterChannel>((ref) {
  return StepCounterChannel();
});

class StepCounterNotifier extends StateNotifier<StepCounterStatus> {
  StepCounterNotifier(
    this._channel,
    this._repository,
    this._prefsNotifier,
    bool initialPrefEnabled,
  ) : super(
          StepCounterStatus(
            enabled: initialPrefEnabled,
            todayKey: DaylogDateUtils.toDateKey(DaylogDateUtils.today()),
          ),
        ) {
    _channel.setOnStepsUpdated(_handleLiveUpdate);
  }

  final StepCounterChannel _channel;
  final JournalRepository _repository;
  final PreferencesNotifier _prefsNotifier;

  bool _syncInFlight = false;

  Future<void> _handleLiveUpdate(StepCounterStatus updated) async {
    if (!mounted) return;
    state = updated.copyWith(isLoading: false, isSyncing: false);
    if (updated.dailySteps.isNotEmpty) {
      await _repository.syncDailySteps(updated.dailySteps);
    }
  }

  /// Refreshes native step sensor status and automatically syncs all captured
  /// daily counts into SQLite [DailyEntries].
  Future<void> refreshAndSync() async {
    if (_syncInFlight || !mounted) return;
    _syncInFlight = true;
    state = state.copyWith(isSyncing: true);
    try {
      final status = await _channel.getStatus();
      if (!mounted) return;
      if (status != null) {
        state = status.copyWith(isLoading: false, isSyncing: false);
        if (_prefsNotifier.state.stepTrackingEnabled != status.enabled) {
          await _prefsNotifier.setStepTrackingEnabled(status.enabled);
        }
        if (status.dailySteps.isNotEmpty) {
          await _repository.syncDailySteps(status.dailySteps);
        }
      } else {
        state = state.copyWith(isLoading: false, isSyncing: false);
      }
    } finally {
      _syncInFlight = false;
    }
  }

  Future<StepEnableOutcome> setTrackingEnabled(bool enabled) async {
    if (!enabled) {
      state = state.copyWith(isSyncing: true);
      final updated = await _channel.setEnabled(false);
      await _prefsNotifier.setStepTrackingEnabled(false);
      if (!mounted) return StepEnableOutcome.enabled;
      state = (updated ?? state.copyWith(enabled: false))
          .copyWith(isLoading: false, isSyncing: false);
      return StepEnableOutcome.enabled;
    }

    state = state.copyWith(isSyncing: true);
    final current = await _channel.getStatus();
    if (!mounted) return StepEnableOutcome.sensorUnavailable;

    if (current != null && !current.sensorAvailable) {
      state = current.copyWith(isLoading: false, isSyncing: false);
      return StepEnableOutcome.sensorUnavailable;
    }

    var permitted = current?.hasPermission ?? false;
    if (!permitted) {
      permitted = await _channel.requestPermission();
    }
    if (!mounted) return StepEnableOutcome.permissionDenied;

    if (!permitted) {
      state = (current ?? state).copyWith(
        hasPermission: false,
        enabled: false,
        isLoading: false,
        isSyncing: false,
      );
      return StepEnableOutcome.permissionDenied;
    }

    final updated = await _channel.setEnabled(true);
    await _prefsNotifier.setStepTrackingEnabled(true);
    if (!mounted) return StepEnableOutcome.enabled;

    final next = (updated ??
            state.copyWith(
              hasPermission: true,
              enabled: true,
            ))
        .copyWith(isLoading: false, isSyncing: false);
    state = next;
    if (next.dailySteps.isNotEmpty) {
      await _repository.syncDailySteps(next.dailySteps);
    }
    return StepEnableOutcome.enabled;
  }

  Future<bool> openAppSettings() => _channel.openAppSettings();

  @override
  void dispose() {
    _channel.setOnStepsUpdated(null);
    super.dispose();
  }
}

final stepCounterProvider =
    StateNotifierProvider<StepCounterNotifier, StepCounterStatus>((ref) {
  final channel = ref.watch(stepCounterChannelProvider);
  final repo = ref.watch(journalRepositoryProvider);
  final prefsNotifier = ref.watch(userPreferencesProvider.notifier);
  final initialEnabled = ref.read(userPreferencesProvider).stepTrackingEnabled;
  return StepCounterNotifier(channel, repo, prefsNotifier, initialEnabled);
});
