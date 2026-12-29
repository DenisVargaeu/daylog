import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/date_utils.dart';
import '../../../shared/models/activity_type.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/mood_level.dart';

enum AnalyticsRange {
  week('Week', 7),
  month('Month', 30),
  quarter('90D', 90),
  year('Year', 365);

  const AnalyticsRange(this.label, this.approxDays);
  final String label;
  final int approxDays;
}

/// A single bucket along the analytics x-axis (a calendar day for week/month/90d,
/// or a calendar month for the yearly overview).
///
/// Any metric whose value is `null` means NO data was recorded in that bucket;
/// it is never treated as zero.
@immutable
class AnalyticsBucket {
  const AnalyticsBucket({
    required this.index,
    required this.label,
    required this.tooltipLabel,
    required this.entryCount,
    this.avgSleepMinutes,
    this.avgSleepQuality,
    this.sleepSampleCount = 0,
    this.totalActivityMinutes,
    this.activeDaysCount = 0,
    this.avgMoodScore,
    this.moodSampleCount = 0,
    this.avgHydrationMl,
    this.hydrationSampleCount = 0,
    this.avgWeightKg,
    this.weightSampleCount = 0,
    this.avgFoodCalories,
    this.foodSampleCount = 0,
    this.avgBurnedCalories,
    this.burnedSampleCount = 0,
  });

  final int index;
  final String label;
  final String tooltipLabel;
  final int entryCount;

  final double? avgSleepMinutes;
  final double? avgSleepQuality;
  final int sleepSampleCount;

  /// Null when no physical activity was recorded in this bucket.
  final int? totalActivityMinutes;
  final int activeDaysCount;

  final double? avgMoodScore;
  final int moodSampleCount;

  final double? avgHydrationMl;
  final int hydrationSampleCount;

  final double? avgWeightKg;
  final int weightSampleCount;

  /// Null when no food/snack entries were recorded in this bucket.
  final double? avgFoodCalories;
  final int foodSampleCount;

  /// Null when no physical activity burn was recorded in this bucket.
  final double? avgBurnedCalories;
  final int burnedSampleCount;
}

@immutable
class HabitStat {
  const HabitStat({
    required this.habit,
    required this.completedCount,
    required this.recordedDaysInRange,
  });

  final HabitDefinition habit;
  final int completedCount;
  final int recordedDaysInRange;

  double get rateOfRecordedDays =>
      recordedDaysInRange == 0 ? 0 : completedCount / recordedDaysInRange;
}

@immutable
class ActivityTypeBreakdown {
  const ActivityTypeBreakdown({
    required this.type,
    required this.totalMinutes,
    required this.sessionCount,
  });

  final ActivityType type;
  final int totalMinutes;
  final int sessionCount;
}

@immutable
class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.range,
    required this.startDate,
    required this.endDate,
    required this.rangeTitle,
    required this.buckets,
    required this.loggedDaysCount,
    required this.totalCalendarDays,
    required this.avgSleepMinutes,
    required this.minSleepMinutes,
    required this.maxSleepMinutes,
    required this.sleepDaysCount,
    required this.avgSleepQuality,
    required this.totalActivityMinutes,
    required this.activeDaysCount,
    required this.avgActiveDayMinutes,
    required this.activityBreakdown,
    required this.avgMoodScore,
    required this.moodDaysCount,
    required this.moodDistribution,
    required this.avgHydrationMl,
    required this.hydrationDaysCount,
    required this.weightDaysCount,
    required this.latestWeightKg,
    required this.earliestWeightKg,
    required this.totalFoodCalories,
    required this.avgFoodCalories,
    required this.foodDaysCount,
    required this.totalBurnedCalories,
    required this.avgBurnedCalories,
    required this.burnedDaysCount,
    required this.habitStats,
    this.avgCaffeineMg,
    this.caffeineDaysCount = 0,
    this.totalCaffeineDrinks = 0,
    this.lateCaffeineDaysCount = 0,
    this.avgSleepWithLateCaffeineMinutes,
    this.lateCaffeineSleepDays = 0,
    this.avgSleepWithoutLateCaffeineMinutes,
    this.noLateCaffeineSleepDays = 0,
    this.tagBreakdown = const [],
  });

  final AnalyticsRange range;
  final DateTime startDate;
  final DateTime endDate;
  final String rangeTitle;
  final List<AnalyticsBucket> buckets;

  final int loggedDaysCount;
  final int totalCalendarDays;

  final int? avgSleepMinutes;
  final int? minSleepMinutes;
  final int? maxSleepMinutes;
  final int sleepDaysCount;
  final double? avgSleepQuality;

  final int totalActivityMinutes;
  final int activeDaysCount;
  final int? avgActiveDayMinutes;
  final List<ActivityTypeBreakdown> activityBreakdown;

  final double? avgMoodScore;
  final int moodDaysCount;
  final Map<MoodLevel, int> moodDistribution;

  final int? avgHydrationMl;
  final int hydrationDaysCount;

  final int weightDaysCount;
  final double? latestWeightKg;
  final double? earliestWeightKg;

  final int totalFoodCalories;
  final int? avgFoodCalories;
  final int foodDaysCount;

  final int totalBurnedCalories;
  final int? avgBurnedCalories;
  final int burnedDaysCount;

  final List<HabitStat> habitStats;

  /// Average daily caffeine intake (mg) across days with caffeine logged.
  final int? avgCaffeineMg;
  final int caffeineDaysCount;
  final int totalCaffeineDrinks;
  final int lateCaffeineDaysCount;

  /// Neutral sleep comparison on days with recorded sleep: late caffeine (>= 14:00)
  /// vs. days without late caffeine. Strictly computed from real logged days only.
  final int? avgSleepWithLateCaffeineMinutes;
  final int lateCaffeineSleepDays;
  final int? avgSleepWithoutLateCaffeineMinutes;
  final int noLateCaffeineSleepDays;

  /// Frequency of day tags recorded within the selected period, sorted descending.
  final List<({String tagKey, int count})> tagBreakdown;
}

/// Pure analytics computation engine.
///
/// Guarantees:
/// - Missing days are represented as `null` in buckets and excluded from averages.
/// - Zero is never fabricated for unrecorded days.
abstract final class AnalyticsCalculator {
  static final DateFormat _shortMonthDay = DateFormat('MMM d');
  static final DateFormat _monthAbbr = DateFormat('MMM');
  static final DateFormat _monthYear = DateFormat('MMM y');
  static final DateFormat _weekday = DateFormat('E');

  /// Computes an [AnalyticsSnapshot] for [range] shifted by [periodOffset]
  /// (`0` = latest window ending today, `-1` = previous window, etc.).
  static AnalyticsSnapshot compute({
    required List<DailyRecord> allRecords,
    required List<HabitDefinition> activeHabits,
    required AnalyticsRange range,
    int periodOffset = 0,
    DateTime? now,
  }) {
    final today = DaylogDateUtils.dateOnly(now ?? DateTime.now());
    final safeOffset = periodOffset > 0 ? 0 : periodOffset;

    if (range == AnalyticsRange.year) {
      return _computeYearly(
        allRecords: allRecords,
        activeHabits: activeHabits,
        today: today,
        yearOffset: safeOffset,
      );
    }

    final spanDays = range.approxDays;
    final endDate = today.add(Duration(days: safeOffset * spanDays));
    final startDate = endDate.subtract(Duration(days: spanDays - 1));

    final recordsByKey = <String, DailyRecord>{};
    final inRangeRecords = <DailyRecord>[];
    for (final r in allRecords) {
      final d = r.date;
      if (!d.isBefore(startDate) && !d.isAfter(endDate)) {
        recordsByKey[r.dateKey] = r;
        inRangeRecords.add(r);
      }
    }

    final days = DaylogDateUtils.daysInRange(startDate, endDate);
    final buckets = <AnalyticsBucket>[];

    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final key = DaylogDateUtils.toDateKey(day);
      final record = recordsByKey[key];

      final label = switch (range) {
        AnalyticsRange.week => _weekday.format(day),
        AnalyticsRange.month => '${day.day}',
        AnalyticsRange.quarter => _shortMonthDay.format(day),
        AnalyticsRange.year => _monthAbbr.format(day),
      };

      final activeMins = record?.totalActivityMinutes ?? 0;
      final hasFood = record != null && record.foodLogs.isNotEmpty;
      final hasActivity = record != null && record.activities.isNotEmpty;

      buckets.add(
        AnalyticsBucket(
          index: i,
          label: label,
          tooltipLabel: DaylogDateUtils.formatShortDate(day),
          entryCount: record != null ? 1 : 0,
          avgSleepMinutes: record?.sleepMinutes?.toDouble(),
          avgSleepQuality: record?.sleepQuality?.score.toDouble(),
          sleepSampleCount: record?.sleepMinutes != null ? 1 : 0,
          totalActivityMinutes: activeMins > 0 ? activeMins : null,
          activeDaysCount: activeMins > 0 ? 1 : 0,
          avgMoodScore: record?.mood?.score.toDouble(),
          moodSampleCount: record?.mood != null ? 1 : 0,
          avgHydrationMl:
              (record?.hydrationMl != null && record!.hydrationMl! > 0)
                  ? record.hydrationMl!.toDouble()
                  : null,
          hydrationSampleCount:
              (record?.hydrationMl != null && record!.hydrationMl! > 0) ? 1 : 0,
          avgWeightKg: record?.weightKg,
          weightSampleCount: record?.weightKg != null ? 1 : 0,
          avgFoodCalories: hasFood ? record.totalFoodCalories.toDouble() : null,
          foodSampleCount: hasFood ? 1 : 0,
          avgBurnedCalories:
              hasActivity ? record.totalActivityCalories.toDouble() : null,
          burnedSampleCount: hasActivity ? 1 : 0,
        ),
      );
    }

    final rangeTitle =
        '${DaylogDateUtils.formatShortDate(startDate)} – ${DaylogDateUtils.formatShortDate(endDate)}';

    return _buildSnapshot(
      range: range,
      startDate: startDate,
      endDate: endDate,
      rangeTitle: rangeTitle,
      buckets: buckets,
      inRangeRecords: inRangeRecords,
      activeHabits: activeHabits,
      totalCalendarDays: days.length,
    );
  }

  static AnalyticsSnapshot _computeYearly({
    required List<DailyRecord> allRecords,
    required List<HabitDefinition> activeHabits,
    required DateTime today,
    required int yearOffset,
  }) {
    // Rolling 12-month window ending in today's month (shifted by yearOffset years).
    final endMonth = DateTime(today.year + yearOffset, today.month, 1);
    final startMonth = DateTime(endMonth.year, endMonth.month - 11, 1);
    final endDate = yearOffset == 0
        ? today
        : DateTime(endMonth.year, endMonth.month + 1, 0);

    final inRangeRecords = allRecords.where((r) {
      final d = r.date;
      return !d.isBefore(startMonth) && !d.isAfter(endDate);
    }).toList();

    final buckets = <AnalyticsBucket>[];
    for (var i = 0; i < 12; i++) {
      final mStart = DateTime(startMonth.year, startMonth.month + i, 1);
      final mEnd = DateTime(mStart.year, mStart.month + 1, 0);

      final monthRecords = inRangeRecords.where((r) {
        final d = r.date;
        return !d.isBefore(mStart) && !d.isAfter(mEnd);
      }).toList();

      final sleepVals = monthRecords
          .where((r) => r.sleepMinutes != null)
          .map((r) => r.sleepMinutes!)
          .toList();
      final sleepQualVals = monthRecords
          .where((r) => r.sleepQuality != null)
          .map((r) => r.sleepQuality!.score)
          .toList();
      final moodVals = monthRecords
          .where((r) => r.mood != null)
          .map((r) => r.mood!.score)
          .toList();
      final hydrationVals = monthRecords
          .where((r) => r.hydrationMl != null && r.hydrationMl! > 0)
          .map((r) => r.hydrationMl!)
          .toList();
      final weightVals = monthRecords
          .where((r) => r.weightKg != null)
          .map((r) => r.weightKg!)
          .toList();
      final foodCalVals = monthRecords
          .where((r) => r.foodLogs.isNotEmpty)
          .map((r) => r.totalFoodCalories)
          .toList();
      final burnCalVals = monthRecords
          .where((r) => r.activities.isNotEmpty)
          .map((r) => r.totalActivityCalories)
          .toList();

      var activeTotal = 0;
      var activeDays = 0;
      for (final r in monthRecords) {
        if (r.totalActivityMinutes > 0) {
          activeTotal += r.totalActivityMinutes;
          activeDays++;
        }
      }

      buckets.add(
        AnalyticsBucket(
          index: i,
          label: _monthAbbr.format(mStart),
          tooltipLabel: _monthYear.format(mStart),
          entryCount: monthRecords.length,
          avgSleepMinutes: sleepVals.isEmpty
              ? null
              : sleepVals.reduce((a, b) => a + b) / sleepVals.length,
          avgSleepQuality: sleepQualVals.isEmpty
              ? null
              : sleepQualVals.reduce((a, b) => a + b) / sleepQualVals.length,
          sleepSampleCount: sleepVals.length,
          totalActivityMinutes: activeTotal > 0 ? activeTotal : null,
          activeDaysCount: activeDays,
          avgMoodScore: moodVals.isEmpty
              ? null
              : moodVals.reduce((a, b) => a + b) / moodVals.length,
          moodSampleCount: moodVals.length,
          avgHydrationMl: hydrationVals.isEmpty
              ? null
              : hydrationVals.reduce((a, b) => a + b) / hydrationVals.length,
          hydrationSampleCount: hydrationVals.length,
          avgWeightKg: weightVals.isEmpty
              ? null
              : weightVals.reduce((a, b) => a + b) / weightVals.length,
          weightSampleCount: weightVals.length,
          avgFoodCalories: foodCalVals.isEmpty
              ? null
              : foodCalVals.reduce((a, b) => a + b) / foodCalVals.length,
          foodSampleCount: foodCalVals.length,
          avgBurnedCalories: burnCalVals.isEmpty
              ? null
              : burnCalVals.reduce((a, b) => a + b) / burnCalVals.length,
          burnedSampleCount: burnCalVals.length,
        ),
      );
    }

    final totalDays = endDate.difference(startMonth).inDays + 1;
    final rangeTitle =
        '${_monthYear.format(startMonth)} – ${_monthYear.format(endMonth)}';

    return _buildSnapshot(
      range: AnalyticsRange.year,
      startDate: startMonth,
      endDate: endDate,
      rangeTitle: rangeTitle,
      buckets: buckets,
      inRangeRecords: inRangeRecords,
      activeHabits: activeHabits,
      totalCalendarDays: totalDays,
    );
  }

  static AnalyticsSnapshot _buildSnapshot({
    required AnalyticsRange range,
    required DateTime startDate,
    required DateTime endDate,
    required String rangeTitle,
    required List<AnalyticsBucket> buckets,
    required List<DailyRecord> inRangeRecords,
    required List<HabitDefinition> activeHabits,
    required int totalCalendarDays,
  }) {
    // Sort chronological ascending for earliest/latest measurements.
    final chronological = List<DailyRecord>.from(inRangeRecords)
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    // Sleep aggregates (strictly recorded sleep entries only)
    final sleepMinutesList = chronological
        .where((r) => r.sleepMinutes != null)
        .map((r) => r.sleepMinutes!)
        .toList();
    final sleepQualityList = chronological
        .where((r) => r.sleepQuality != null)
        .map((r) => r.sleepQuality!.score)
        .toList();

    final avgSleep = sleepMinutesList.isEmpty
        ? null
        : (sleepMinutesList.reduce((a, b) => a + b) / sleepMinutesList.length)
            .round();
    final minSleep = sleepMinutesList.isEmpty
        ? null
        : sleepMinutesList.reduce((a, b) => a < b ? a : b);
    final maxSleep = sleepMinutesList.isEmpty
        ? null
        : sleepMinutesList.reduce((a, b) => a > b ? a : b);
    final avgSleepQuality = sleepQualityList.isEmpty
        ? null
        : sleepQualityList.reduce((a, b) => a + b) / sleepQualityList.length;

    // Activity aggregates
    var totalActivityMins = 0;
    var activeDays = 0;
    final minsByType = <ActivityType, int>{};
    final sessionsByType = <ActivityType, int>{};

    for (final r in chronological) {
      if (r.totalActivityMinutes > 0) {
        totalActivityMins += r.totalActivityMinutes;
        activeDays++;
      }
      for (final act in r.activities) {
        minsByType[act.type] =
            (minsByType[act.type] ?? 0) + act.durationMinutes;
        sessionsByType[act.type] = (sessionsByType[act.type] ?? 0) + 1;
      }
    }

    final breakdown = [
      for (final entry in minsByType.entries)
        ActivityTypeBreakdown(
          type: entry.key,
          totalMinutes: entry.value,
          sessionCount: sessionsByType[entry.key] ?? 0,
        ),
    ]..sort((a, b) => b.totalMinutes.compareTo(a.totalMinutes));

    // Mood aggregates
    final moodDistribution = <MoodLevel, int>{
      for (final level in MoodLevel.values) level: 0,
    };
    var moodSum = 0;
    var moodDays = 0;
    for (final r in chronological) {
      if (r.mood != null) {
        moodDistribution[r.mood!] = (moodDistribution[r.mood!] ?? 0) + 1;
        moodSum += r.mood!.score;
        moodDays++;
      }
    }

    // Hydration aggregates (only days with recorded hydration > 0)
    final hydrationVals = chronological
        .where((r) => r.hydrationMl != null && r.hydrationMl! > 0)
        .map((r) => r.hydrationMl!)
        .toList();
    final avgHydration = hydrationVals.isEmpty
        ? null
        : (hydrationVals.reduce((a, b) => a + b) / hydrationVals.length)
            .round();

    // Weight aggregates (neutral trend, only recorded days)
    final weightVals = chronological
        .where((r) => r.weightKg != null)
        .map((r) => r.weightKg!)
        .toList();

    // Approximate energy estimates (strictly recorded days only; never zero-filled)
    final foodCalVals = chronological
        .where((r) => r.foodLogs.isNotEmpty)
        .map((r) => r.totalFoodCalories)
        .toList();
    final totalFoodKcal = foodCalVals.fold(0, (a, b) => a + b);
    final avgFoodKcal = foodCalVals.isEmpty
        ? null
        : (totalFoodKcal / foodCalVals.length).round();

    final burnCalVals = chronological
        .where((r) => r.activities.isNotEmpty)
        .map((r) => r.totalActivityCalories)
        .toList();
    final totalBurnKcal = burnCalVals.fold(0, (a, b) => a + b);
    final avgBurnKcal = burnCalVals.isEmpty
        ? null
        : (totalBurnKcal / burnCalVals.length).round();

    // Habit consistency
    final habitStats = [
      for (final habit in activeHabits)
        HabitStat(
          habit: habit,
          completedCount: chronological
              .where((r) => r.completedHabitIds.contains(habit.id))
              .length,
          recordedDaysInRange: chronological.length,
        ),
    ]..sort((a, b) => b.completedCount.compareTo(a.completedCount));

    // Caffeine & afternoon/evening timing vs. sleep (strictly real logged days)
    final caffeineTotals = <int>[];
    var totalCaffeineDrinks = 0;
    var lateCaffeineDays = 0;
    final sleepWithLateCaff = <int>[];
    final sleepWithoutLateCaff = <int>[];
    final tagCounts = <String, int>{};

    for (final r in chronological) {
      if (r.caffeineLogs.isNotEmpty) {
        caffeineTotals.add(r.totalCaffeineMg);
        totalCaffeineDrinks += r.caffeineLogs.length;
        if (r.hasLateCaffeine) {
          lateCaffeineDays++;
        }
      }
      if (r.sleepMinutes != null) {
        if (r.hasLateCaffeine) {
          sleepWithLateCaff.add(r.sleepMinutes!);
        } else {
          sleepWithoutLateCaff.add(r.sleepMinutes!);
        }
      }
      for (final tag in r.dayTags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }

    final avgCaff = caffeineTotals.isEmpty
        ? null
        : (caffeineTotals.reduce((a, b) => a + b) / caffeineTotals.length)
            .round();
    final avgSleepLateCaff = sleepWithLateCaff.isEmpty
        ? null
        : (sleepWithLateCaff.reduce((a, b) => a + b) / sleepWithLateCaff.length)
            .round();
    final avgSleepNoLateCaff = sleepWithoutLateCaff.isEmpty
        ? null
        : (sleepWithoutLateCaff.reduce((a, b) => a + b) /
                sleepWithoutLateCaff.length)
            .round();
    final tagBreakdown = [
      for (final e in tagCounts.entries) (tagKey: e.key, count: e.value),
    ]..sort((a, b) {
        final cmp = b.count.compareTo(a.count);
        return cmp != 0 ? cmp : a.tagKey.compareTo(b.tagKey);
      });

    return AnalyticsSnapshot(
      range: range,
      startDate: startDate,
      endDate: endDate,
      rangeTitle: rangeTitle,
      buckets: buckets,
      loggedDaysCount: chronological.length,
      totalCalendarDays: totalCalendarDays,
      avgSleepMinutes: avgSleep,
      minSleepMinutes: minSleep,
      maxSleepMinutes: maxSleep,
      sleepDaysCount: sleepMinutesList.length,
      avgSleepQuality: avgSleepQuality,
      totalActivityMinutes: totalActivityMins,
      activeDaysCount: activeDays,
      avgActiveDayMinutes:
          activeDays == 0 ? null : (totalActivityMins / activeDays).round(),
      activityBreakdown: breakdown,
      avgMoodScore: moodDays == 0 ? null : moodSum / moodDays,
      moodDaysCount: moodDays,
      moodDistribution: moodDistribution,
      avgHydrationMl: avgHydration,
      hydrationDaysCount: hydrationVals.length,
      weightDaysCount: weightVals.length,
      latestWeightKg: weightVals.isEmpty ? null : weightVals.last,
      earliestWeightKg: weightVals.isEmpty ? null : weightVals.first,
      totalFoodCalories: totalFoodKcal,
      avgFoodCalories: avgFoodKcal,
      foodDaysCount: foodCalVals.length,
      totalBurnedCalories: totalBurnKcal,
      avgBurnedCalories: avgBurnKcal,
      burnedDaysCount: burnCalVals.length,
      habitStats: habitStats,
      avgCaffeineMg: avgCaff,
      caffeineDaysCount: caffeineTotals.length,
      totalCaffeineDrinks: totalCaffeineDrinks,
      lateCaffeineDaysCount: lateCaffeineDays,
      avgSleepWithLateCaffeineMinutes: avgSleepLateCaff,
      lateCaffeineSleepDays: sleepWithLateCaff.length,
      avgSleepWithoutLateCaffeineMinutes: avgSleepNoLateCaff,
      noLateCaffeineSleepDays: sleepWithoutLateCaff.length,
      tagBreakdown: List.unmodifiable(tagBreakdown),
    );
  }
}
