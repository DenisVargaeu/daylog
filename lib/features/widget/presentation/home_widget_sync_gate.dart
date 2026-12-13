import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/models/daily_record.dart';
import '../../journal/data/journal_repository.dart';
import '../../security/data/app_lock_service.dart';
import '../../settings/data/preferences_repository.dart';
import '../data/home_widget_service.dart';

/// Keeps the Android Home Screen Widget in sync with today's journal record,
/// applies pending offline `+250 ml` water taps into SQLite on launch/resume,
/// and handles deep-link route taps (`/journal`, `/home`) from the widget.
class HomeWidgetSyncGate extends ConsumerStatefulWidget {
  const HomeWidgetSyncGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<HomeWidgetSyncGate> createState() => _HomeWidgetSyncGateState();
}

class _HomeWidgetSyncGateState extends ConsumerState<HomeWidgetSyncGate>
    with WidgetsBindingObserver {
  late final HomeWidgetService _service;
  HomeWidgetSnapshot? _lastPushedSnapshot;
  bool _drainingPendingWater = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _service = ref.read(homeWidgetServiceProvider);
    _service.setCallbacks(
      onPendingWaterChanged: _drainPendingWater,
      onRouteRequested: _handleRouteRequest,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _drainPendingWater();
      _consumeLaunchRoute();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.clearCallbacks();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _drainPendingWater();
      final todayKey = DaylogDateUtils.toDateKey(DateTime.now());
      if (_lastPushedSnapshot != null &&
          _lastPushedSnapshot!.dateKey != todayKey &&
          mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _drainPendingWater() async {
    if (_drainingPendingWater || !mounted) return;
    _drainingPendingWater = true;
    try {
      final pending =
          await ref.read(homeWidgetServiceProvider).consumePendingWater();
      if (pending == null || !mounted) return;
      await ref
          .read(journalRepositoryProvider)
          .addHydration(pending.dateKey, pending.deltaMl);
    } catch (_) {
      // Never crash lifecycle sync on transient DB/channel errors
    } finally {
      _drainingPendingWater = false;
    }
  }

  Future<void> _consumeLaunchRoute() async {
    final route =
        await ref.read(homeWidgetServiceProvider).consumeLaunchRoute();
    if (route != null && mounted) {
      _handleRouteRequest(route);
    }
  }

  void _handleRouteRequest(String route) {
    if (!mounted) return;
    final prefs = ref.read(userPreferencesProvider);
    if (!prefs.hasCompletedSetup) return;
    if (route == '/home' || route == '/journal') {
      ref.read(appRouterProvider).go(route);
    }
  }

  void _scheduleWidgetPush(HomeWidgetSnapshot snapshot) {
    if (_lastPushedSnapshot == snapshot) return;
    _lastPushedSnapshot = snapshot;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(homeWidgetServiceProvider).updateWidget(snapshot);
    });
  }

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(allRecordsProvider);
    final habitsAsync = ref.watch(activeHabitsProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final lockState = ref.watch(appLockProvider);

    final records = recordsAsync.valueOrNull;
    final habits = habitsAsync.valueOrNull;
    if (records != null && habits != null) {
      final now = DateTime.now();
      final todayKey = DaylogDateUtils.toDateKey(now);
      DailyRecord? todayRecord;
      for (final record in records) {
        if (record.dateKey == todayKey) {
          todayRecord = record;
          break;
        }
      }

      final snapshot = HomeWidgetSnapshot.fromData(
        todayRecord: todayRecord,
        activeHabitsCount: habits.length,
        prefs: prefs,
        l10n: context.l10n,
        isLockEnabled: lockState.isEnabled,
        now: now,
      );
      _scheduleWidgetPush(snapshot);
    }

    return widget.child;
  }
}
