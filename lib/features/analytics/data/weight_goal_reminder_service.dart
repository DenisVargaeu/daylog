import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/unit_converter.dart';
import '../../../shared/models/user_preferences.dart';
import '../domain/weight_goal_calculator.dart';

/// Bridges Daylog's optional personal weight / BMI trend summary notification
/// to Android's native 100% offline [AlarmManager] scheduler via MethodChannel.
class WeightGoalReminderService {
  const WeightGoalReminderService({
    MethodChannel? channel,
  }) : _channel = channel ?? _defaultChannel;

  static const MethodChannel _defaultChannel =
      MethodChannel('com.daylog.daylog/med_reminders');

  final MethodChannel _channel;

  Future<bool> hasNotificationPermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('hasNotificationPermission');
      return result ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestNotificationPermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      return result ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<void> syncReminder({
    required UserPreferences prefs,
    required WeightGoalProjection projection,
    required AppLocalizations l10n,
    DateTime? now,
  }) async {
    final payload = buildSyncPayload(
      prefs: prefs,
      projection: projection,
      l10n: l10n,
      now: now,
    );
    try {
      await _channel.invokeMethod<bool>(
        'syncWeightGoalReminder',
        jsonEncode(payload),
      );
    } on MissingPluginException {
      // Headless / test environment without Android platform channel.
    } on PlatformException {
      // Ignore platform scheduling errors gracefully so journal saves never fail.
    }
  }

  /// Builds the localized notification payload consumed by
  /// `WeightGoalReminderScheduler.kt`.
  static Map<String, dynamic> buildSyncPayload({
    required UserPreferences prefs,
    required WeightGoalProjection projection,
    required AppLocalizations l10n,
    DateTime? now,
  }) {
    final enabled = prefs.weightGoalEnabled &&
        prefs.weightGoalNotifyEnabled &&
        projection.isActive;
    final todayKey = DaylogDateUtils.toDateKey(now ?? DateTime.now());
    final summaryBody = buildSummaryMessage(
      projection: projection,
      prefs: prefs,
      l10n: l10n,
    );
    final unloggedBody = buildUnloggedPrompt(
      projection: projection,
      prefs: prefs,
      l10n: l10n,
    );

    return {
      'enabled': enabled,
      'hour': prefs.weightGoalNotifyHour,
      'minute': prefs.weightGoalNotifyMinute,
      'channelName': l10n.t('weight_goal_notif_channel_name'),
      'channelDescription': l10n.t('weight_goal_notif_channel_desc'),
      'title': l10n.t('weight_goal_notif_title'),
      'summaryBody': summaryBody,
      'unloggedBody': unloggedBody,
      'loggedDateKey': projection.loggedToday ? todayKey : '',
    };
  }

  /// Formats a concise, calm, neutral one-sentence summary of [projection]
  /// suitable for notifications and compact inline previews.
  static String buildSummaryMessage({
    required WeightGoalProjection projection,
    required UserPreferences prefs,
    required AppLocalizations l10n,
  }) {
    final targetLabel = formatTargetLabel(
      projection: projection,
      prefs: prefs,
      l10n: l10n,
    );

    return switch (projection.status) {
      WeightGoalStatus.disabled => '',
      WeightGoalStatus.missingHeight => l10n.t('weight_goal_missing_height'),
      WeightGoalStatus.noWeightData => l10n.t('weight_goal_no_weight_data'),
      WeightGoalStatus.reached => l10n.tf('weight_goal_reached_summary', {
          'target': targetLabel,
        }),
      WeightGoalStatus.insufficientData =>
        l10n.tf('weight_goal_insufficient_summary', {
          'count': projection.sampleCount,
          'required': WeightGoalCalculator.minWeighInsForTrend,
        }),
      WeightGoalStatus.onTrack => l10n.tf('weight_goal_on_track_summary', {
          'days': projection.estimatedDays ?? 1,
          'date': projection.estimatedDate != null
              ? DaylogDateUtils.formatShortDate(
                  projection.estimatedDate!,
                  locale: l10n.languageCode,
                )
              : '',
          'target': targetLabel,
        }),
      WeightGoalStatus.notTrendingTowardGoal =>
        l10n.tf('weight_goal_not_trending_summary', {
          'target': targetLabel,
        }),
    };
  }

  static String buildUnloggedPrompt({
    required WeightGoalProjection projection,
    required UserPreferences prefs,
    required AppLocalizations l10n,
  }) {
    if (projection.status == WeightGoalStatus.missingHeight) {
      return l10n.t('weight_goal_notif_unlogged_height');
    }
    return l10n.t('weight_goal_notif_unlogged');
  }

  static String formatTargetLabel({
    required WeightGoalProjection projection,
    required UserPreferences prefs,
    required AppLocalizations l10n,
  }) {
    if (projection.goalType == WeightGoalType.bmi &&
        projection.targetBmi != null) {
      final bmiStr = projection.targetBmi!.toStringAsFixed(1);
      if (projection.targetWeightKg != null) {
        final wStr = UnitConverter.formatWeight(
          projection.targetWeightKg!,
          prefs.weightUnit,
        );
        return 'BMI $bmiStr ($wStr)';
      }
      return 'BMI $bmiStr';
    }
    if (projection.targetWeightKg != null) {
      return UnitConverter.formatWeight(
        projection.targetWeightKg!,
        prefs.weightUnit,
      );
    }
    return '';
  }
}

final weightGoalReminderServiceProvider = Provider<WeightGoalReminderService>(
  (ref) => const WeightGoalReminderService(),
);
