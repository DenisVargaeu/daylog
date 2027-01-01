import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../shared/models/activity_type.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/user_preferences.dart';

/// Category of a locally computed personal pattern / correlation.
enum PersonalInsightKind {
  stepsMood,
  sleepMood,
  lateCaffeineSleep,
  screenTimeSleep,
  activityMood,
  hydrationMood,
  breathingPulse,
  tagMood,
  tagSleep,
}

/// Unit style used when formatting the two compared group averages.
enum InsightMetricUnit {
  moodScore,
  sleepMinutes,
  pulseBpm,
}

/// One statistically grounded, strictly offline, neutral personal comparison
/// computed exclusively over recorded days (never inventing missing data).
@immutable
class PersonalInsight {
  const PersonalInsight({
    required this.kind,
    required this.metricUnit,
    required this.groupAMean,
    required this.groupBMean,
    required this.groupACount,
    required this.groupBCount,
    required this.strengthScore,
    this.thresholdInt,
    this.tagName,
  });

  final PersonalInsightKind kind;
  final InsightMetricUnit metricUnit;

  /// Mean of the featured condition group (e.g., high steps, late caffeine, tag present).
  final double groupAMean;

  /// Mean of the baseline comparison group (e.g., lower steps, no late caffeine, without tag).
  final double groupBMean;

  final int groupACount;
  final int groupBCount;

  /// Relative ranking score combining magnitude & sample size for ordering.
  final double strengthScore;

  /// Optional threshold used for the split (e.g., `8000` steps, `450` sleep min, `180` screen min).
  final int? thresholdInt;

  /// Optional Day Tag label for [PersonalInsightKind.tagMood] / [PersonalInsightKind.tagSleep].
  final String? tagName;

  /// Signed difference `groupAMean - groupBMean`.
  double get delta => groupAMean - groupBMean;

  int get totalSampleDays => groupACount + groupBCount;
}

/// Output snapshot produced by [OfflineInsightsCalculator].
@immutable
class OfflineInsightsSnapshot {
  const OfflineInsightsSnapshot({
    required this.insights,
    required this.analyzedDaysCount,
    required this.minimumDaysNeeded,
  });

  final List<PersonalInsight> insights;
  final int analyzedDaysCount;
  final int minimumDaysNeeded;

  bool get hasInsights => insights.isNotEmpty;
}

/// 100% offline, deterministic, missing-data-safe statistical pattern detector.
///
/// Rules:
/// - Never invents missing days or treats unrecorded metrics as `0`.
/// - Every comparison requires at least [minGroupSize] (`3`) real logged days
///   in **both** compared groups (minimum `6` paired days total).
/// - Ignores tiny noisy differences below domain-specific meaningful thresholds.
/// - Strictly neutral, non-medical personal summary only.
abstract final class OfflineInsightsCalculator {
  static const int minGroupSize = 3;
  static const int lateCaffeineCutoffHour = 15; // 15:00 local time
  static const int screenTimeSplitMinutes = 180; // 3 hours

  static OfflineInsightsSnapshot calculate({
    required List<DailyRecord> records,
    required UserPreferences prefs,
    int maxInsights = 6,
  }) {
    final insights = <PersonalInsight>[];

    // 1. Steps vs. Mood (days >= step goal vs. below step goal)
    final stepThreshold = prefs.targetDailySteps.clamp(3000, 20000);
    _addSplitInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.stepsMood,
      metricUnit: InsightMetricUnit.moodScore,
      thresholdInt: stepThreshold,
      minDelta: 0.35,
      scaleDenominator: 1.0,
      hasFactor: (r) => r.steps != null && r.steps! > 0,
      inGroupA: (r) => r.steps! >= stepThreshold,
      metricOf: (r) => r.mood?.score.toDouble(),
    );

    // 2. Sleep vs. Mood (days >= sleep target vs. shorter sleep)
    final sleepThreshold = prefs.targetSleepMinutes.clamp(360, 600);
    _addSplitInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.sleepMood,
      metricUnit: InsightMetricUnit.moodScore,
      thresholdInt: sleepThreshold,
      minDelta: 0.35,
      scaleDenominator: 1.0,
      hasFactor: (r) => r.sleepMinutes != null && r.sleepMinutes! > 0,
      inGroupA: (r) => r.sleepMinutes! >= sleepThreshold,
      metricOf: (r) => r.mood?.score.toDouble(),
    );

    // 3. Late Caffeine (>= 15:00) vs. Sleep duration
    _addSplitInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.lateCaffeineSleep,
      metricUnit: InsightMetricUnit.sleepMinutes,
      thresholdInt: lateCaffeineCutoffHour,
      minDelta: 20.0,
      scaleDenominator: 45.0,
      hasFactor: (r) => r.sleepMinutes != null && r.sleepMinutes! > 0,
      inGroupA: (r) => r.caffeineLogs.any(
        (c) => (_parseHour(c.timeOfDay) ?? -1) >= lateCaffeineCutoffHour,
      ),
      metricOf: (r) => r.sleepMinutes?.toDouble(),
    );

    // 4. Screen Time vs. Sleep duration (<= 3h vs > 3h)
    _addSplitInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.screenTimeSleep,
      metricUnit: InsightMetricUnit.sleepMinutes,
      thresholdInt: screenTimeSplitMinutes,
      minDelta: 20.0,
      scaleDenominator: 45.0,
      hasFactor: (r) => r.screenTimeMinutes != null && r.screenTimeMinutes! > 0,
      inGroupA: (r) => r.screenTimeMinutes! <= screenTimeSplitMinutes,
      metricOf: (r) => r.sleepMinutes?.toDouble(),
    );

    // 5. Physical Activity vs. Mood
    _addSplitInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.activityMood,
      metricUnit: InsightMetricUnit.moodScore,
      minDelta: 0.35,
      scaleDenominator: 1.0,
      hasFactor: (r) => r.mood != null,
      inGroupA: (r) => r.activities.isNotEmpty,
      metricOf: (r) => r.mood?.score.toDouble(),
    );

    // 6. Hydration vs. Mood (days >= target hydration vs. below)
    final hydroThreshold = prefs.targetHydrationMl.clamp(1000, 4500);
    _addSplitInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.hydrationMood,
      metricUnit: InsightMetricUnit.moodScore,
      thresholdInt: hydroThreshold,
      minDelta: 0.35,
      scaleDenominator: 1.0,
      hasFactor: (r) => r.hydrationMl != null && r.hydrationMl! > 0,
      inGroupA: (r) => r.hydrationMl! >= hydroThreshold,
      metricOf: (r) => r.mood?.score.toDouble(),
    );

    // 7. Breathing sessions vs. Resting Pulse BPM
    _addSplitInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.breathingPulse,
      metricUnit: InsightMetricUnit.pulseBpm,
      minDelta: 3.0,
      scaleDenominator: 8.0,
      hasFactor: (r) => r.pulseBpm != null,
      inGroupA: (r) =>
          r.activities.any((a) => a.type == ActivityType.breathing) ||
          r.dayTags.any((t) => t.toLowerCase() == 'breathing'),
      metricOf: (r) => r.pulseBpm?.toDouble(),
    );

    // 8. Strongest Day Tag association (Mood & Sleep)
    _addStrongestTagInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.tagMood,
      metricUnit: InsightMetricUnit.moodScore,
      minDelta: 0.45,
      scaleDenominator: 1.0,
      metricOf: (r) => r.mood?.score.toDouble(),
    );
    _addStrongestTagInsight(
      out: insights,
      records: records,
      kind: PersonalInsightKind.tagSleep,
      metricUnit: InsightMetricUnit.sleepMinutes,
      minDelta: 25.0,
      scaleDenominator: 45.0,
      metricOf: (r) => r.sleepMinutes?.toDouble(),
    );

    insights.sort((a, b) => b.strengthScore.compareTo(a.strengthScore));

    return OfflineInsightsSnapshot(
      insights: List.unmodifiable(insights.take(maxInsights)),
      analyzedDaysCount: records.length,
      minimumDaysNeeded: minGroupSize * 2,
    );
  }

  static void _addSplitInsight({
    required List<PersonalInsight> out,
    required List<DailyRecord> records,
    required PersonalInsightKind kind,
    required InsightMetricUnit metricUnit,
    required double minDelta,
    required double scaleDenominator,
    required bool Function(DailyRecord r) hasFactor,
    required bool Function(DailyRecord r) inGroupA,
    required double? Function(DailyRecord r) metricOf,
    int? thresholdInt,
    String? tagName,
  }) {
    final groupA = <double>[];
    final groupB = <double>[];

    for (final r in records) {
      if (!hasFactor(r)) continue;
      final value = metricOf(r);
      if (value == null) continue;
      if (inGroupA(r)) {
        groupA.add(value);
      } else {
        groupB.add(value);
      }
    }

    if (groupA.length < minGroupSize || groupB.length < minGroupSize) return;

    final meanA = groupA.reduce((a, b) => a + b) / groupA.length;
    final meanB = groupB.reduce((a, b) => a + b) / groupB.length;
    final absDelta = (meanA - meanB).abs();
    if (absDelta < minDelta) return;

    final sampleWeight = math.sqrt(math.min(groupA.length, groupB.length));
    final strength = (absDelta / scaleDenominator) * sampleWeight;

    out.add(
      PersonalInsight(
        kind: kind,
        metricUnit: metricUnit,
        groupAMean: meanA,
        groupBMean: meanB,
        groupACount: groupA.length,
        groupBCount: groupB.length,
        strengthScore: strength,
        thresholdInt: thresholdInt,
        tagName: tagName,
      ),
    );
  }

  static void _addStrongestTagInsight({
    required List<PersonalInsight> out,
    required List<DailyRecord> records,
    required PersonalInsightKind kind,
    required InsightMetricUnit metricUnit,
    required double minDelta,
    required double scaleDenominator,
    required double? Function(DailyRecord r) metricOf,
  }) {
    final tagNames = <String, String>{};
    for (final r in records) {
      for (final tag in r.dayTags) {
        final key = tag.trim().toLowerCase();
        if (key.isEmpty || key == 'breathing') continue;
        tagNames.putIfAbsent(key, () => tag.trim());
      }
    }

    PersonalInsight? best;
    for (final entry in tagNames.entries) {
      final candidates = <PersonalInsight>[];
      _addSplitInsight(
        out: candidates,
        records: records,
        kind: kind,
        metricUnit: metricUnit,
        minDelta: minDelta,
        scaleDenominator: scaleDenominator,
        hasFactor: (r) => metricOf(r) != null,
        inGroupA: (r) =>
            r.dayTags.any((t) => t.trim().toLowerCase() == entry.key),
        metricOf: metricOf,
        tagName: entry.value,
      );
      if (candidates.isNotEmpty) {
        final cand = candidates.single;
        if (best == null || cand.strengthScore > best.strengthScore) {
          best = cand;
        }
      }
    }

    if (best != null) {
      out.add(best);
    }
  }

  static int? _parseHour(String timeOfDay) {
    final parts = timeOfDay.split(':');
    if (parts.isEmpty) return null;
    return int.tryParse(parts.first.trim());
  }
}
