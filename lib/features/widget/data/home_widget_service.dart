import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';

/// Pending hydration delta tapped directly on the Android Home Screen Widget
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

/// Serializable snapshot pushed to the native Android Home Screen Widget.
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
    required this.moodText,
    required this.activityText,
    required this.habitsText,
    required this.hideDetails,
    required this.labelWater,
    required this.labelMood,
    required this.labelActivity,
    required this.labelHabits,
    required this.labelLogToday,
    required this.labelLogged,
    required this.labelNotLogged,
    required this.labelPrivate,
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
    final moodText =
        todayRecord?.mood != null ? l10n.moodLabel(todayRecord!.mood!) : '—';
    final activityMinutes = todayRecord?.totalActivityMinutes ?? 0;
    final activityText = activityMinutes > 0
        ? UnitConverter.formatActivityDuration(activityMinutes)
        : '—';

    final completedHabits = todayRecord?.completedHabitIds.length ?? 0;
    final habitsText =
        activeHabitsCount > 0 ? '$completedHabits/$activeHabitsCount' : '—';

    final hideDetails = isLockEnabled && prefs.hideWidgetDetailsWhenLocked;

    return HomeWidgetSnapshot(
      dateKey: dateKey,
      dateLabel: dateLabel,
      hasEntry: todayRecord?.hasAnyContent ?? false,
      waterMl: waterMl,
      waterUnit: prefs.hydrationUnit.name,
      waterStepMl: UnitConverter.quickHydrationStepMl(prefs.hydrationUnit),
      waterStepLabel: UnitConverter.quickHydrationStepLabel(
        prefs.hydrationUnit,
      ),
      moodText: moodText,
      activityText: activityText,
      habitsText: habitsText,
      hideDetails: hideDetails,
      labelWater: l10n.t('widget_water'),
      labelMood: l10n.t('widget_mood'),
      labelActivity: l10n.t('widget_activity'),
      labelHabits: l10n.t('widget_habits'),
      labelLogToday: l10n.t('widget_log_today'),
      labelLogged: l10n.t('home_logged_today'),
      labelNotLogged: l10n.t('home_not_logged'),
      labelPrivate: l10n.t('widget_private'),
    );
  }

  final String dateKey;
  final String dateLabel;
  final bool hasEntry;
  final int waterMl;
  final String waterUnit;
  final int waterStepMl;
  final String waterStepLabel;
  final String moodText;
  final String activityText;
  final String habitsText;
  final bool hideDetails;
  final String labelWater;
  final String labelMood;
  final String labelActivity;
  final String labelHabits;
  final String labelLogToday;
  final String labelLogged;
  final String labelNotLogged;
  final String labelPrivate;

  Map<String, Object?> toMap() {
    return {
      'dateKey': dateKey,
      'dateLabel': dateLabel,
      'hasEntry': hasEntry,
      'waterMl': waterMl,
      'waterUnit': waterUnit,
      'waterStepMl': waterStepMl,
      'waterStepLabel': waterStepLabel,
      'moodText': moodText,
      'activityText': activityText,
      'habitsText': habitsText,
      'hideDetails': hideDetails,
      'labelWater': labelWater,
      'labelMood': labelMood,
      'labelActivity': labelActivity,
      'labelHabits': labelHabits,
      'labelLogToday': labelLogToday,
      'labelLogged': labelLogged,
      'labelNotLogged': labelNotLogged,
      'labelPrivate': labelPrivate,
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
            moodText == other.moodText &&
            activityText == other.activityText &&
            habitsText == other.habitsText &&
            hideDetails == other.hideDetails &&
            labelWater == other.labelWater &&
            labelMood == other.labelMood &&
            labelActivity == other.labelActivity &&
            labelHabits == other.labelHabits &&
            labelLogToday == other.labelLogToday &&
            labelLogged == other.labelLogged &&
            labelNotLogged == other.labelNotLogged &&
            labelPrivate == other.labelPrivate;
  }

  @override
  int get hashCode => Object.hash(
        dateKey,
        dateLabel,
        hasEntry,
        waterMl,
        waterUnit,
        waterStepMl,
        waterStepLabel,
        moodText,
        activityText,
        habitsText,
        hideDetails,
        labelWater,
        labelMood,
        labelActivity,
        labelHabits,
        labelLogToday,
        labelLogged,
        labelNotLogged,
        labelPrivate,
      );
}

/// Platform bridge communicating with `DaylogHomeWidgetProvider` on Android.
///
/// Fails gracefully with safe no-ops on non-Android platforms and headless tests.
class HomeWidgetService {
  HomeWidgetService([MethodChannel? channel])
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.daylog.daylog/home_widget';

  final MethodChannel _channel;

  void setCallbacks({
    required VoidCallback onPendingWaterChanged,
    required ValueChanged<String> onRouteRequested,
  }) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPendingWaterChanged':
          onPendingWaterChanged();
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
      if (dateKey is String && deltaMl is num && deltaMl.toInt() > 0) {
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

  Future<String?> consumeLaunchRoute() async {
    try {
      final route = await _channel.invokeMethod<String>('consumeLaunchRoute');
      if (route == '/home' || route == '/journal') return route;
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

  Future<bool> requestPinWidget() async {
    try {
      return await _channel.invokeMethod<bool>('requestPinWidget') ?? false;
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
