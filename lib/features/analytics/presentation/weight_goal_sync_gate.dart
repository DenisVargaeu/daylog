import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';
import '../../journal/data/journal_repository.dart';
import '../../settings/data/preferences_repository.dart';
import '../data/weight_goal_reminder_service.dart';
import '../domain/weight_goal_calculator.dart';

/// Invisible root gate that keeps Android's offline [AlarmManager] daily
/// weight/BMI trend summary notification synchronized whenever records,
/// goal settings, units, language, or the current day change.
class WeightGoalSyncGate extends ConsumerStatefulWidget {
  const WeightGoalSyncGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<WeightGoalSyncGate> createState() => _WeightGoalSyncGateState();
}

class _WeightGoalSyncGateState extends ConsumerState<WeightGoalSyncGate>
    with WidgetsBindingObserver {
  String? _lastSignature;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Force re-sync on day boundary / app resume so loggedDateKey stays fresh.
      _lastSignature = null;
      final records = ref.read(allRecordsProvider).valueOrNull;
      final prefs = ref.read(userPreferencesProvider);
      if (records != null) {
        _syncIfNeeded(prefs, records);
      }
    }
  }

  void _syncIfNeeded(UserPreferences prefs, List<DailyRecord> records) {
    final now = DateTime.now();
    final todayKey = DaylogDateUtils.toDateKey(now);
    final projection = WeightGoalCalculator.calculate(
      prefs: prefs,
      records: records,
      now: now,
    );
    final sig = [
      todayKey,
      prefs.language.code,
      prefs.weightUnit.name,
      prefs.weightGoalEnabled,
      prefs.weightGoalType.key,
      prefs.targetWeightKg,
      prefs.targetBmi,
      prefs.weightGoalNotifyEnabled,
      prefs.weightGoalNotifyHour,
      prefs.weightGoalNotifyMinute,
      projection.status.name,
      projection.loggedToday,
      projection.targetWeightKg,
      projection.currentWeightKg,
      projection.estimatedDays,
      projection.sampleCount,
    ].join('|');

    if (sig == _lastSignature) return;
    _lastSignature = sig;

    final l10n = AppLocalizations(prefs.language.locale);
    ref.read(weightGoalReminderServiceProvider).syncReminder(
          prefs: prefs,
          projection: projection,
          l10n: l10n,
          now: now,
        );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final recordsAsync = ref.watch(allRecordsProvider);
    final records = recordsAsync.valueOrNull;
    if (records != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncIfNeeded(prefs, records);
      });
    }
    return widget.child;
  }
}
