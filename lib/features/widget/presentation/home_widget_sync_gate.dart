import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';
import '../../journal/data/journal_repository.dart';
import '../../security/data/app_lock_service.dart';
import '../../settings/data/preferences_repository.dart';
import '../data/home_widget_service.dart';

/// Keeps all 4 Android Home Screen Widgets in sync with today's journal record,
/// applies pending offline water and mood taps into SQLite on launch/resume,
/// and handles deep-link route taps (`/home`, `/journal`, `/ideas`).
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
  bool _drainingPendingData = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _service = ref.read(homeWidgetServiceProvider);
    _service.setCallbacks(
      onPendingDataChanged: _drainPendingWidgetData,
      onRouteRequested: _handleRouteRequest,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _drainPendingWidgetData();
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
      _drainPendingWidgetData();
      final todayKey = DaylogDateUtils.toDateKey(DateTime.now());
      if (ref.read(currentDateKeyProvider) != todayKey) {
        ref.read(currentDateKeyProvider.notifier).state = todayKey;
      }
      if (_lastPushedSnapshot != null &&
          _lastPushedSnapshot!.dateKey != todayKey &&
          mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _drainPendingWidgetData() async {
    if (_drainingPendingData || !mounted) return;
    _drainingPendingData = true;
    try {
      final repo = ref.read(journalRepositoryProvider);

      final pendingWater = await _service.consumePendingWater();
      if (pendingWater != null && mounted) {
        await repo.addHydration(pendingWater.dateKey, pendingWater.deltaMl);
      }

      final pendingMood = await _service.consumePendingMood();
      if (pendingMood != null && mounted) {
        await repo.setMood(pendingMood.dateKey, pendingMood.mood);
      }
    } catch (_) {
      // Never crash lifecycle sync on transient DB/channel errors
    } finally {
      _drainingPendingData = false;
    }
  }

  Future<void> _consumeLaunchRoute() async {
    final route = await _service.consumeLaunchRoute();
    if (route != null && mounted) {
      _handleRouteRequest(route);
    }
  }

  void _handleRouteRequest(String route) {
    if (!mounted) return;
    final prefs = ref.read(userPreferencesProvider);
    if (!prefs.hasCompletedSetup) return;
    if (route == '/ideas' &&
        prefs.suggestionMode == ActivitySuggestionMode.off) {
      ref.read(appRouterProvider).go('/home');
      return;
    }
    if (route == '/home' ||
        route == '/journal' ||
        route == '/ideas' ||
        route == '/more/steps' ||
        route == '/more/screen-time' ||
        route == '/more/medications') {
      ref.read(appRouterProvider).go(route);
    }
  }

  void _scheduleWidgetPush(HomeWidgetSnapshot snapshot) {
    if (_lastPushedSnapshot == snapshot) return;
    _lastPushedSnapshot = snapshot;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _service.updateWidget(snapshot);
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
