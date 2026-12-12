import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../shared/models/activity_type.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';

/// A single approximate movement idea computed to roughly offset remaining
/// logged food & snack calories.
@immutable
class ActivitySuggestion {
  const ActivitySuggestion({
    required this.type,
    required this.intensity,
    required this.durationMinutes,
    required this.estimatedBurnKcal,
    required this.tagline,
  });

  final ActivityType type;
  final ActivityIntensity intensity;
  final int durationMinutes;
  final int estimatedBurnKcal;
  final String tagline;

  /// Whether this single activity would exceed a comfortable 90-minute session
  /// and is better split across activities or viewed as a rough equivalent only.
  bool get isLongSession => durationMinutes > 90;

  ActivityItem toActivityItem() => ActivityItem(
        type: type,
        durationMinutes: durationMinutes,
        intensity: intensity,
        estimatedCalories: estimatedBurnKcal,
      );
}

/// Complete neutral summary for the Activity Ideas tab based on today's
/// persisted food logs, already-logged physical activities, and user mode.
@immutable
class ActivitySuggestionPlan {
  const ActivitySuggestionPlan({
    required this.mode,
    required this.extraMarginKcal,
    required this.intakeKcal,
    required this.burnedKcal,
    required this.targetBurnKcal,
    required this.remainingKcal,
    required this.progress,
    required this.suggestions,
    this.appliedWeightKg,
  });

  final ActivitySuggestionMode mode;
  final int extraMarginKcal;
  final int intakeKcal;
  final int burnedKcal;
  final int targetBurnKcal;
  final int remainingKcal;
  final double progress;
  final List<ActivitySuggestion> suggestions;

  /// When non-null, movement burn rates and durations were scaled using this
  /// logged body weight (kg) rather than the default 70 kg reference.
  final double? appliedWeightKg;

  bool get isDisabled => mode == ActivitySuggestionMode.off;
  bool get hasFoodLogged => intakeKcal > 0;
  bool get isTargetMet => hasFoodLogged && remainingKcal == 0;
}

/// Pure, non-medical movement equivalence calculator.
///
/// Accounts for both logged food/snack intake and physical activities already
/// recorded today. All values are rough reference approximations only.
abstract final class ActivitySuggestionEngine {
  static const _catalog = [
    (
      type: ActivityType.walk,
      defaultIntensity: ActivityIntensity.moderate,
      tagline: 'Easy everyday walk outdoors or indoors',
    ),
    (
      type: ActivityType.cycle,
      defaultIntensity: ActivityIntensity.moderate,
      tagline: 'Steady ride on a bike or stationary trainer',
    ),
    (
      type: ActivityType.run,
      defaultIntensity: ActivityIntensity.moderate,
      tagline: 'Comfortable jog or steady run',
    ),
    (
      type: ActivityType.swim,
      defaultIntensity: ActivityIntensity.moderate,
      tagline: 'Low-impact laps at an even pace',
    ),
    (
      type: ActivityType.strength,
      defaultIntensity: ActivityIntensity.moderate,
      tagline: 'Bodyweight or resistance session',
    ),
    (
      type: ActivityType.sport,
      defaultIntensity: ActivityIntensity.vigorous,
      tagline: 'Active ball game, racket sport, or skating',
    ),
    (
      type: ActivityType.hike,
      defaultIntensity: ActivityIntensity.moderate,
      tagline: 'Trail walk or uphill route',
    ),
    (
      type: ActivityType.yoga,
      defaultIntensity: ActivityIntensity.light,
      tagline: 'Calm flow and mobility session',
    ),
    (
      type: ActivityType.stretch,
      defaultIntensity: ActivityIntensity.light,
      tagline: 'Gentle full-body stretching',
    ),
  ];

  static ActivitySuggestionPlan compute({
    required DailyRecord? todayRecord,
    required ActivitySuggestionMode mode,
    required int extraMarginKcal,
    ActivityIntensity? intensityFilter,
    double? userWeightKg,
  }) {
    final intake = todayRecord?.totalFoodCalories ?? 0;
    final burned = todayRecord?.totalActivityCalories ?? 0;
    final safeMargin = extraMarginKcal.clamp(100, 300);
    final effectiveWeight = userWeightKg?.clamp(25.0, 250.0);

    if (mode == ActivitySuggestionMode.off || intake <= 0) {
      return ActivitySuggestionPlan(
        mode: mode,
        extraMarginKcal: safeMargin,
        intakeKcal: intake,
        burnedKcal: burned,
        targetBurnKcal: 0,
        remainingKcal: 0,
        progress: 0,
        suggestions: const [],
        appliedWeightKg: effectiveWeight,
      );
    }

    final targetBurn =
        mode == ActivitySuggestionMode.extra ? intake + safeMargin : intake;
    final remaining = math.max(0, targetBurn - burned);
    final progress =
        targetBurn == 0 ? 0.0 : (burned / targetBurn).clamp(0.0, 1.0);

    if (remaining == 0) {
      return ActivitySuggestionPlan(
        mode: mode,
        extraMarginKcal: safeMargin,
        intakeKcal: intake,
        burnedKcal: burned,
        targetBurnKcal: targetBurn,
        remainingKcal: 0,
        progress: 1.0,
        suggestions: const [],
        appliedWeightKg: effectiveWeight,
      );
    }

    final suggestions = <ActivitySuggestion>[];
    for (final entry in _catalog) {
      final intensity = intensityFilter ?? entry.defaultIntensity;
      final kcalPerMin = entry.type.kcalPerMinute(
        intensity: intensity,
        weightKg: effectiveWeight,
      );
      if (kcalPerMin <= 0) continue;

      final exactMinutes = remaining / kcalPerMin;
      // Round up to clean 5-minute increments (minimum 5 minutes).
      final roundedMinutes = math.max(5, ((exactMinutes / 5).ceil()) * 5);
      final estBurn = entry.type.estimateCalories(
        roundedMinutes,
        intensity: intensity,
        weightKg: effectiveWeight,
      );

      suggestions.add(
        ActivitySuggestion(
          type: entry.type,
          intensity: intensity,
          durationMinutes: roundedMinutes,
          estimatedBurnKcal: estBurn,
          tagline: entry.tagline,
        ),
      );
    }

    // Sort shortest / most achievable sessions first.
    suggestions.sort((a, b) => a.durationMinutes.compareTo(b.durationMinutes));

    return ActivitySuggestionPlan(
      mode: mode,
      extraMarginKcal: safeMargin,
      intakeKcal: intake,
      burnedKcal: burned,
      targetBurnKcal: targetBurn,
      remainingKcal: remaining,
      progress: progress,
      suggestions: List.unmodifiable(suggestions),
      appliedWeightKg: effectiveWeight,
    );
  }
}
