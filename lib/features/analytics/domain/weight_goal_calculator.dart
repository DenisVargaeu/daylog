import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';

/// Outcome state of a personal Weight / BMI trend projection.
enum WeightGoalStatus {
  /// Feature disabled or no valid numeric goal set.
  disabled,

  /// BMI goal is configured, but no height measurement exists yet.
  missingHeight,

  /// No weight measurements have been logged yet.
  noWeightData,

  /// Latest weight is already within the goal tolerance band (`±0.3 kg`).
  reached,

  /// Fewer than [WeightGoalCalculator.minWeighInsForTrend] distinct dated
  /// weigh-ins exist in the recent window to compute a reliable trend.
  insufficientData,

  /// Recent linear trend is moving steadily toward the personal target.
  onTrack,

  /// Recent linear trend is flat or moving away from the personal target
  /// (estimated completion date cannot be determined at current pace).
  notTrendingTowardGoal,
}

/// Immutable mathematical projection toward a user-defined weight or BMI goal.
///
/// Strictly an approximate mathematical trend computed solely from real
/// recorded days — never invents missing entries and is not medical advice.
@immutable
class WeightGoalProjection {
  const WeightGoalProjection({
    required this.status,
    required this.goalType,
    required this.loggedToday,
    this.targetWeightKg,
    this.targetBmi,
    this.resolvedHeightCm,
    this.currentWeightKg,
    this.remainingKg,
    this.weeklyRateKg,
    this.estimatedDays,
    this.estimatedDate,
    this.sampleCount = 0,
  });

  final WeightGoalStatus status;
  final WeightGoalType goalType;
  final bool loggedToday;

  /// Effective goal weight in kg (either entered directly or derived from
  /// [targetBmi] and [resolvedHeightCm]).
  final double? targetWeightKg;
  final double? targetBmi;
  final double? resolvedHeightCm;
  final double? currentWeightKg;

  /// Signed delta (`targetWeightKg - currentWeightKg`). Negative when aiming
  /// lower, positive when aiming higher.
  final double? remainingKg;

  /// Ordinary-least-squares linear trend slope expressed in kg per 7 days.
  final double? weeklyRateKg;

  /// Approximate calendar days remaining at current linear pace (`1..3650`).
  final int? estimatedDays;

  /// Approximate local calendar date when target would be reached.
  final DateTime? estimatedDate;

  /// Number of real dated weigh-ins used for the linear regression window.
  final int sampleCount;

  bool get isActive => status != WeightGoalStatus.disabled;
}

/// Pure-Dart mathematical calculator for personal weight / BMI goal projections.
abstract final class WeightGoalCalculator {
  /// Tolerance band around target weight considered "reached" (`±0.3 kg`).
  static const double reachedToleranceKg = 0.3;

  /// Minimum distinct dated weigh-ins required to estimate a trend reliably.
  static const int minWeighInsForTrend = 3;

  /// Primary lookback window (days) for linear trend estimation.
  static const int primaryWindowDays = 14;

  /// Fallback lookback window (days) when fewer than 3 weigh-ins exist in 14d.
  static const int fallbackWindowDays = 30;

  /// Minimum daily slope magnitude (`0.005 kg/day` ≈ `0.035 kg/week`) to treat
  /// a trend as actively moving rather than flat.
  static const double minDailySlopeKg = 0.005;

  /// Caps extreme multi-decade projections at 10 years (`3650` days).
  static const int maxProjectedDays = 3650;

  /// Valid adult-only BMI goal bounds (prevents unsafe underweight targets).
  static const double minTargetBmi = 18.5;
  static const double maxTargetBmi = 40.0;

  /// Valid personal target weight bounds in canonical kg.
  static const double minTargetWeightKg = 30.0;
  static const double maxTargetWeightKg = 250.0;

  /// Computes a calm, missing-data-safe trend projection from [records].
  static WeightGoalProjection calculate({
    required UserPreferences prefs,
    required List<DailyRecord> records,
    DateTime? now,
  }) {
    final today = DaylogDateUtils.dateOnly(now ?? DateTime.now());
    final todayKey = DaylogDateUtils.toDateKey(today);

    if (!prefs.weightGoalEnabled) {
      return WeightGoalProjection(
        status: WeightGoalStatus.disabled,
        goalType: prefs.weightGoalType,
        loggedToday: false,
      );
    }

    // Collect valid weight entries & resolve latest height up to today.
    final sorted = List<DailyRecord>.from(records)
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    double? latestHeightCm;
    double? todayHeightCm;
    bool loggedToday = false;
    final weightPoints = <({DateTime date, double kg})>[];

    for (final rec in sorted) {
      final date = DaylogDateUtils.tryParseDateKey(rec.dateKey);
      if (date == null || date.isAfter(today)) continue;

      if (rec.heightCm != null && rec.heightCm! > 0) {
        latestHeightCm = rec.heightCm;
        if (rec.dateKey == todayKey) {
          todayHeightCm = rec.heightCm;
        }
      }
      if (rec.weightKg != null && rec.weightKg! > 0) {
        weightPoints.add((date: date, kg: rec.weightKg!));
        if (rec.dateKey == todayKey) {
          loggedToday = true;
        }
      }
    }

    final resolvedHeight = todayHeightCm ?? latestHeightCm;

    // Resolve effective target weight in kg.
    double? targetKg;
    if (prefs.weightGoalType == WeightGoalType.weight) {
      final raw = prefs.targetWeightKg;
      if (raw == null || raw < minTargetWeightKg || raw > maxTargetWeightKg) {
        return WeightGoalProjection(
          status: WeightGoalStatus.disabled,
          goalType: prefs.weightGoalType,
          loggedToday: loggedToday,
        );
      }
      targetKg = raw;
    } else {
      final rawBmi = prefs.targetBmi;
      if (rawBmi == null || rawBmi < minTargetBmi || rawBmi > maxTargetBmi) {
        return WeightGoalProjection(
          status: WeightGoalStatus.disabled,
          goalType: prefs.weightGoalType,
          loggedToday: loggedToday,
        );
      }
      if (resolvedHeight == null) {
        return WeightGoalProjection(
          status: WeightGoalStatus.missingHeight,
          goalType: prefs.weightGoalType,
          loggedToday: loggedToday,
          targetBmi: rawBmi,
          currentWeightKg: weightPoints.isEmpty ? null : weightPoints.last.kg,
        );
      }
      final heightM = resolvedHeight / 100.0;
      targetKg = double.parse((rawBmi * heightM * heightM).toStringAsFixed(1));
    }

    if (weightPoints.isEmpty) {
      return WeightGoalProjection(
        status: WeightGoalStatus.noWeightData,
        goalType: prefs.weightGoalType,
        loggedToday: false,
        targetWeightKg: targetKg,
        targetBmi:
            prefs.weightGoalType == WeightGoalType.bmi ? prefs.targetBmi : null,
        resolvedHeightCm: resolvedHeight,
      );
    }

    final latestPoint = weightPoints.last;
    final currentKg = latestPoint.kg;
    final remainingKg = targetKg - currentKg;

    if (remainingKg.abs() <= reachedToleranceKg) {
      return WeightGoalProjection(
        status: WeightGoalStatus.reached,
        goalType: prefs.weightGoalType,
        loggedToday: loggedToday,
        targetWeightKg: targetKg,
        targetBmi:
            prefs.weightGoalType == WeightGoalType.bmi ? prefs.targetBmi : null,
        resolvedHeightCm: resolvedHeight,
        currentWeightKg: currentKg,
        remainingKg: remainingKg,
        sampleCount: weightPoints.length,
      );
    }

    // Select recent real weigh-ins (14d window, expanding to 30d if < 3 pts).
    final primaryCutoff =
        latestPoint.date.subtract(const Duration(days: primaryWindowDays));
    var window = weightPoints
        .where((p) => !p.date.isBefore(primaryCutoff))
        .toList(growable: false);

    if (window.length < minWeighInsForTrend) {
      final fallbackCutoff =
          latestPoint.date.subtract(const Duration(days: fallbackWindowDays));
      window = weightPoints
          .where((p) => !p.date.isBefore(fallbackCutoff))
          .toList(growable: false);
    }

    if (window.length < minWeighInsForTrend) {
      return WeightGoalProjection(
        status: WeightGoalStatus.insufficientData,
        goalType: prefs.weightGoalType,
        loggedToday: loggedToday,
        targetWeightKg: targetKg,
        targetBmi:
            prefs.weightGoalType == WeightGoalType.bmi ? prefs.targetBmi : null,
        resolvedHeightCm: resolvedHeight,
        currentWeightKg: currentKg,
        remainingKg: remainingKg,
        sampleCount: window.length,
      );
    }

    // Ordinary Least Squares (OLS) slope in kg per calendar day.
    final baseDate = window.first.date;
    final xs = window
        .map((p) => p.date.difference(baseDate).inDays.toDouble())
        .toList(growable: false);
    final ys = window.map((p) => p.kg).toList(growable: false);

    final n = window.length.toDouble();
    final meanX = xs.reduce((a, b) => a + b) / n;
    final meanY = ys.reduce((a, b) => a + b) / n;

    double numerator = 0;
    double denominator = 0;
    for (var i = 0; i < window.length; i++) {
      final dx = xs[i] - meanX;
      numerator += dx * (ys[i] - meanY);
      denominator += dx * dx;
    }

    if (denominator <= 0) {
      return WeightGoalProjection(
        status: WeightGoalStatus.insufficientData,
        goalType: prefs.weightGoalType,
        loggedToday: loggedToday,
        targetWeightKg: targetKg,
        targetBmi:
            prefs.weightGoalType == WeightGoalType.bmi ? prefs.targetBmi : null,
        resolvedHeightCm: resolvedHeight,
        currentWeightKg: currentKg,
        remainingKg: remainingKg,
        sampleCount: window.length,
      );
    }

    final dailySlopeKg = numerator / denominator;
    final weeklyRateKg = dailySlopeKg * 7.0;

    final movingTowardGoal = (dailySlopeKg * remainingKg) > 0 &&
        dailySlopeKg.abs() >= minDailySlopeKg;

    if (!movingTowardGoal) {
      return WeightGoalProjection(
        status: WeightGoalStatus.notTrendingTowardGoal,
        goalType: prefs.weightGoalType,
        loggedToday: loggedToday,
        targetWeightKg: targetKg,
        targetBmi:
            prefs.weightGoalType == WeightGoalType.bmi ? prefs.targetBmi : null,
        resolvedHeightCm: resolvedHeight,
        currentWeightKg: currentKg,
        remainingKg: remainingKg,
        weeklyRateKg: weeklyRateKg,
        sampleCount: window.length,
      );
    }

    final rawDays = (remainingKg / dailySlopeKg).round();
    if (rawDays > maxProjectedDays) {
      return WeightGoalProjection(
        status: WeightGoalStatus.notTrendingTowardGoal,
        goalType: prefs.weightGoalType,
        loggedToday: loggedToday,
        targetWeightKg: targetKg,
        targetBmi:
            prefs.weightGoalType == WeightGoalType.bmi ? prefs.targetBmi : null,
        resolvedHeightCm: resolvedHeight,
        currentWeightKg: currentKg,
        remainingKg: remainingKg,
        weeklyRateKg: weeklyRateKg,
        sampleCount: window.length,
      );
    }

    final estimatedDays = rawDays.clamp(1, maxProjectedDays);
    final estimatedDate = today.add(Duration(days: estimatedDays));

    return WeightGoalProjection(
      status: WeightGoalStatus.onTrack,
      goalType: prefs.weightGoalType,
      loggedToday: loggedToday,
      targetWeightKg: targetKg,
      targetBmi:
          prefs.weightGoalType == WeightGoalType.bmi ? prefs.targetBmi : null,
      resolvedHeightCm: resolvedHeight,
      currentWeightKg: currentKg,
      remainingKg: remainingKg,
      weeklyRateKg: weeklyRateKg,
      estimatedDays: estimatedDays,
      estimatedDate: estimatedDate,
      sampleCount: window.length,
    );
  }
}
