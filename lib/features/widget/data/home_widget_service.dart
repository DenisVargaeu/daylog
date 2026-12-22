import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/mood_level.dart';
import '../../../shared/models/user_preferences.dart';

/// Supported native Android Home Screen Widget variants.
enum DaylogWidgetType {
  summary('summary'),
  water('water'),
  mood('mood'),
  energy('energy');

  const DaylogWidgetType(this.key);
  final String key;
}

/// Supported native Android Control Center Quick Settings Tiles.
enum DaylogQuickTileType {
  addWater('add_water'),
  lessWater('less_water'),
  addSleep('add_sleep'),
  quickLog('quick_log'),
  steps('steps');

  const DaylogQuickTileType(this.key);
  final String key;
}

/// Pending hydration delta tapped directly on an Android Home Screen Widget
/// while Daylog was closed or in the background.
@immutable
class PendingWidgetWater {
  const PendingWidgetWater({
    required this.dateKey,
    required this.deltaMl,
  });

  final String dateKey;
  final int deltaMl;
}

/// Pending 1-tap mood check-in tapped on the Quick Mood Android Widget.
@immutable
class PendingWidgetMood {
  const PendingWidgetMood({
    required this.dateKey,
    required this.mood,
  });

  final String dateKey;
  final MoodLevel mood;
}

/// Serializable snapshot pushed to all 4 native Android Home Screen Widgets.
@immutable
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.dateKey,
    required this.dateLabel,
    required this.hasEntry,
    required this.waterMl,
    required this.waterUnit,
    required this.waterStepMl,
    required this.waterStepLabel,
    required this.waterDoubleStepMl,
    required this.waterDoubleStepLabel,
    required this.moodScore,
    required this.moodText,
    required this.activityText,
    this.sleepText = '—',
    this.stepsText = '—',
    required this.habitsText,
    required this.intakeText,
    required this.burnText,
    required this.hideDetails,
    required this.labelWater,
    required this.labelMood,
    required this.labelActivity,
    required this.labelHabits,
    required this.labelLogToday,
    required this.labelLogged,
    required this.labelNotLogged,
    required this.labelPrivate,
    required this.labelEnergyHabits,
    required this.labelIntake,
    required this.labelBurn,
    required this.labelIdeas,
    required this.labelEstOnly,
    required this.moodLabel1,
    required this.moodLabel2,
    required this.moodLabel3,
    required this.moodLabel4,
    required this.moodLabel5,
  });

  factory HomeWidgetSnapshot.fromData({
    required DailyRecord? todayRecord,
    required int activeHabitsCount,
    required UserPreferences prefs,
    required AppLocalizations l10n,
    required bool isLockEnabled,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final dateKey = DaylogDateUtils.toDateKey(current);
    final dateLabel = DateFormat.MMMEd(prefs.language.code).format(current);

    final waterMl = todayRecord?.hydrationMl ?? 0;
    final moodScore = todayRecord?.mood?.score ?? 0;
    final moodText =
        todayRecord?.mood != null ? l10n.moodLabel(todayRecord!.mood!) : '—';
    final activityMinutes = todayRecord?.totalActivityMinutes ?? 0;
    final activityText = activityMinutes > 0
        ? UnitConverter.formatActivityDuration(activityMinutes)
        : '—';
    final sleepMinutes = todayRecord?.sleepMinutes ?? 0;
    final sleepText = sleepMinutes > 0
        ? UnitConverter.formatSleepDuration(sleepMinutes)
        : '—';
    final stepsCount = todayRecord?.steps ?? 0;
    final stepsText =
        stepsCount > 0 ? UnitConverter.formatStepsCount(stepsCount) : '—';

    final completedHabits = todayRecord?.completedHabitIds.length ?? 0;
    final habitsText =
        activeHabitsCount > 0 ? '$completedHabits/$activeHabitsCount' : '—';

    final foodKcal = todayRecord?.totalFoodCalories ?? 0;
    final burnKcal = todayRecord?.totalActivityCalories ?? 0;
    final intakeText = foodKcal > 0 ? '~$foodKcal kcal' : '—';
    final burnText = burnKcal > 0 ? '~$burnKcal kcal' : '—';

    final hideDetails = isLockEnabled && prefs.hideWidgetDetailsWhenLocked;
    final smallStepMl = UnitConverter.quickHydrationStepMl(prefs.hydrationUnit);
    final doubleStepMl = prefs.hydrationUnit == HydrationUnit.flOz ? 473 : 500;
    final doubleStepLabel =
        prefs.hydrationUnit == HydrationUnit.flOz ? '+16 fl oz' : '+500 ml';

    return HomeWidgetSnapshot(
      dateKey: dateKey,
      dateLabel: dateLabel,
      hasEntry: todayRecord?.hasAnyContent ?? false,
      waterMl: waterMl,
      waterUnit: prefs.hydrationUnit.name,
      waterStepMl: smallStepMl,
      waterStepLabel: UnitConverter.quickHydrationStepLabel(
        prefs.hydrationUnit,
      ),
      waterDoubleStepMl: doubleStepMl,
      waterDoubleStepLabel: doubleStepLabel,
      moodScore: moodScore,
      moodText: moodText,
      activityText: activityText,
      sleepText: sleepText,
      stepsText: stepsText,
      habitsText: habitsText,
      intakeText: intakeText,
      burnText: burnText,
      hideDetails: hideDetails,
      labelWater: l10n.t('widget_water'),
      labelMood: l10n.t('widget_mood'),
      labelActivity: l10n.t('widget_activity'),
      labelHabits: l10n.t('widget_habits'),
      labelLogToday: l10n.t('widget_log_today'),
      labelLogged: l10n.t('home_logged_today'),
      labelNotLogged: l10n.t('home_not_logged'),
      labelPrivate: l10n.t('widget_private'),
      labelEnergyHabits: l10n.t('widget_energy_title'),
      labelIntake: l10n.t('widget_intake'),
      labelBurn: l10n.t('widget_burn'),
      labelIdeas: l10n.t('nav_ideas'),
      labelEstOnly: l10n.t('widget_est_only'),
      moodLabel1: l10n.moodLabel(MoodLevel.veryLow),
      moodLabel2: l10n.moodLabel(MoodLevel.low),
      moodLabel3: l10n.moodLabel(MoodLevel.neutral),
      moodLabel4: l10n.moodLabel(MoodLevel.good),
      moodLabel5: l10n.moodLabel(MoodLevel.great),
    );
  }

  final String dateKey;
  final String dateLabel;
  final bool hasEntry;
  final int waterMl;
  final String waterUnit;
  final int waterStepMl;
  final String waterStepLabel;
  final int waterDoubleStepMl;
  final String waterDoubleStepLabel;
  final int moodScore;
  final String moodText;
  final String activityText;
  final String sleepText;
  final String stepsText;
  final String habitsText;
  final String intakeText;
  final String burnText;
  final bool hideDetails;
  final String labelWater;
  final String labelMood;
  final String labelActivity;
  final String labelHabits;
  final String labelLogToday;
  final String labelLogged;
  final String labelNotLogged;
  final String labelPrivate;
  final String labelEnergyHabits;
  final String labelIntake;
  final String labelBurn;
  final String labelIdeas;
  final String labelEstOnly;
  final String moodLabel1;
  final String moodLabel2;
  final String moodLabel3;
  final String moodLabel4;
  final String moodLabel5;

  Map<String, Object?> toMap() {
    return {
      'dateKey': dateKey,
      'dateLabel': dateLabel,
      'hasEntry': hasEntry,
      'waterMl': waterMl,
      'waterUnit': waterUnit,
      'waterStepMl': waterStepMl,
      'waterStepLabel': waterStepLabel,
      'waterDoubleStepMl': waterDoubleStepMl,
      'waterDoubleStepLabel': waterDoubleStepLabel,
      'moodScore': moodScore,
      'moodText': moodText,
      'activityText': activityText,
      'sleepText': sleepText,
      'stepsText': stepsText,
      'habitsText': habitsText,
      'intakeText': intakeText,
      'burnText': burnText,
      'hideDetails': hideDetails,
      'labelWater': labelWater,
      'labelMood': labelMood,
      'labelActivity': labelActivity,
      'labelHabits': labelHabits,
      'labelLogToday': labelLogToday,
      'labelLogged': labelLogged,
      'labelNotLogged': labelNotLogged,
      'labelPrivate': labelPrivate,
      'labelEnergyHabits': labelEnergyHabits,
      'labelIntake': labelIntake,
      'labelBurn': labelBurn,
      'labelIdeas': labelIdeas,
      'labelEstOnly': labelEstOnly,
      'moodLabel1': moodLabel1,
      'moodLabel2': moodLabel2,
      'moodLabel3': moodLabel3,
      'moodLabel4': moodLabel4,
      'moodLabel5': moodLabel5,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is HomeWidgetSnapshot &&
            dateKey == other.dateKey &&
            dateLabel == other.dateLabel &&
            hasEntry == other.hasEntry &&
            waterMl == other.waterMl &&
            waterUnit == other.waterUnit &&
            waterStepMl == other.waterStepMl &&
            waterStepLabel == other.waterStepLabel &&
            waterDoubleStepMl == other.waterDoubleStepMl &&
            waterDoubleStepLabel == other.waterDoubleStepLabel &&
            moodScore == other.moodScore &&
            moodText == other.moodText &&
            activityText == other.activityText &&
            sleepText == other.sleepText &&
            stepsText == other.stepsText &&
            habitsText == other.habitsText &&
            intakeText == other.intakeText &&
            burnText == other.burnText &&
            hideDetails == other.hideDetails &&
            labelWater == other.labelWater &&
            labelMood == other.labelMood &&
            labelActivity == other.labelActivity &&
            labelHabits == other.labelHabits &&
            labelLogToday == other.labelLogToday &&
            labelLogged == other.labelLogged &&
            labelNotLogged == other.labelNotLogged &&
            labelPrivate == other.labelPrivate &&
            labelEnergyHabits == other.labelEnergyHabits &&
            labelIntake == other.labelIntake &&
            labelBurn == other.labelBurn &&
            labelIdeas == other.labelIdeas &&
            labelEstOnly == other.labelEstOnly &&
            moodLabel1 == other.moodLabel1 &&
            moodLabel2 == other.moodLabel2 &&
            moodLabel3 == other.moodLabel3 &&
            moodLabel4 == other.moodLabel4 &&
            moodLabel5 == other.moodLabel5;
  }

  @override
  int get hashCode => Object.hashAll([
        dateKey,
        dateLabel,
        hasEntry,
        waterMl,
        waterUnit,
        waterStepMl,
        waterStepLabel,
        waterDoubleStepMl,
        waterDoubleStepLabel,
        moodScore,
        moodText,
        activityText,
        sleepText,
        stepsText,
        habitsText,
        intakeText,
        burnText,
        hideDetails,
        labelWater,
        labelMood,
        labelActivity,
        labelHabits,
        labelLogToday,
        labelLogged,
        labelNotLogged,
        labelPrivate,
        labelEnergyHabits,
        labelIntake,
        labelBurn,
        labelIdeas,
        labelEstOnly,
        moodLabel1,
        moodLabel2,
        moodLabel3,
        moodLabel4,
        moodLabel5,
      ]);
}

/// Platform bridge communicating with all 4 Android Home Screen Widgets.
///
/// Fails gracefully with safe no-ops on non-Android platforms and headless tests.
class HomeWidgetService {
  HomeWidgetService([MethodChannel? channel])
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.daylog.daylog/home_widget';

  final MethodChannel _channel;

  void setCallbacks({
    required VoidCallback onPendingDataChanged,
    required ValueChanged<String> onRouteRequested,
  }) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPendingWidgetDataChanged':
        case 'onPendingWaterChanged':
          onPendingDataChanged();
        case 'onRouteRequested':
          final route = call.arguments;
          if (route is String && route.isNotEmpty) {
            onRouteRequested(route);
          }
      }
    });
  }

  void clearCallbacks() {
    _channel.setMethodCallHandler(null);
  }

  Future<void> updateWidget(HomeWidgetSnapshot snapshot) async {
    try {
      await _channel.invokeMethod<bool>('updateWidget', snapshot.toMap());
    } on MissingPluginException {
      // Headless tests / non-Android platforms
    } on PlatformException {
      // Ignore transient platform channel errors
    }
  }

  Future<PendingWidgetWater?> consumePendingWater() async {
    try {
      final raw = await _channel
          .invokeMapMethod<String, dynamic>('consumePendingWater');
      if (raw == null) return null;
      final dateKey = raw['dateKey'];
      final deltaMl = raw['deltaMl'];
      if (dateKey is String && deltaMl is num && deltaMl.toInt() != 0) {
        return PendingWidgetWater(
          dateKey: dateKey,
          deltaMl: deltaMl.toInt(),
        );
      }
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<PendingWidgetMood?> consumePendingMood() async {
    try {
      final raw =
          await _channel.invokeMapMethod<String, dynamic>('consumePendingMood');
      if (raw == null) return null;
      final dateKey = raw['dateKey'];
      final score = raw['moodScore'];
      if (dateKey is String && score is num) {
        final mood = MoodLevel.fromScore(score.toInt());
        if (mood != null) {
          return PendingWidgetMood(dateKey: dateKey, mood: mood);
        }
      }
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<String?> consumeLaunchRoute() async {
    try {
      final route = await _channel.invokeMethod<String>('consumeLaunchRoute');
      if (route == '/home' ||
          route == '/journal' ||
          route == '/ideas' ||
          route == '/more/steps' ||
          route == '/more/screen-time' ||
          route == '/more/medications') {
        return route;
      }
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> canPinWidget() async {
    try {
      return await _channel.invokeMethod<bool>('canPinWidget') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestPinWidget([
    DaylogWidgetType type = DaylogWidgetType.summary,
  ]) async {
    try {
      return await _channel.invokeMethod<bool>(
            'requestPinWidget',
            type.key,
          ) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> canRequestQuickTile() async {
    try {
      return await _channel.invokeMethod<bool>('canRequestQuickTile') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestAddQuickTile(DaylogQuickTileType type) async {
    try {
      return await _channel.invokeMethod<bool>(
            'requestAddQuickTile',
            type.key,
          ) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

final homeWidgetServiceProvider = Provider<HomeWidgetService>((ref) {
  return HomeWidgetService();
});

final canPinHomeWidgetProvider = FutureProvider<bool>((ref) {
  return ref.watch(homeWidgetServiceProvider).canPinWidget();
});
