import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/mood_level.dart';

/// Pure summary data computed strictly from real persisted [DailyRecord]s.
/// Unrecorded days are never fabricated or counted as zero.
@immutable
class DashboardSummary {
  const DashboardSummary({
    required this.todayRecord,
    required this.recentRecords,
    required this.totalEntriesCount,
    required this.last7DaysLoggedCount,
    required this.last7DaysAvgSleepMinutes,
    required this.last7DaysSleepSampleCount,
    required this.last7DaysTotalActivityMinutes,
    required this.last7DaysActiveDaysCount,
    required this.longestSleepRecord,
    required this.mostFrequentMood30d,
    required this.mood30dSampleCount,
    required this.activeDays30d,
    this.latestWeightRecord,
  });

  final DailyRecord? todayRecord;
  final List<DailyRecord> recentRecords;
  final int totalEntriesCount;
  final int last7DaysLoggedCount;
  final int? last7DaysAvgSleepMinutes;
  final int last7DaysSleepSampleCount;
  final int last7DaysTotalActivityMinutes;
  final int last7DaysActiveDaysCount;
  final ({int minutes, String dateKey})? longestSleepRecord;
  final MoodLevel? mostFrequentMood30d;
  final int mood30dSampleCount;
  final int activeDays30d;
  final ({double weightKg, String dateKey})? latestWeightRecord;

  factory DashboardSummary.fromRecords(
    List<DailyRecord> allRecords, {
    DateTime? now,
  }) {
    final today = DaylogDateUtils.dateOnly(now ?? DateTime.now());
    final todayKey = DaylogDateUtils.toDateKey(today);
    final sevenDaysAgo = today.subtract(const Duration(days: 6));
    final thirtyDaysAgo = today.subtract(const Duration(days: 29));

    DailyRecord? todayRecord;
    final last7Records = <DailyRecord>[];
    final last30Records = <DailyRecord>[];

    for (final record in allRecords) {
      if (record.dateKey == todayKey) {
        todayRecord = record;
      }
      final date = record.date;
      if (!date.isBefore(sevenDaysAgo) && !date.isAfter(today)) {
        last7Records.add(record);
      }
      if (!date.isBefore(thirtyDaysAgo) && !date.isAfter(today)) {
        last30Records.add(record);
      }
    }

    // Average sleep strictly across recorded sleep days in the last 7 days.
    final sleepDays7 = last7Records
        .where((r) => r.sleepMinutes != null)
        .map((r) => r.sleepMinutes!)
        .toList();
    final avgSleep7 = sleepDays7.isEmpty
        ? null
        : (sleepDays7.reduce((a, b) => a + b) / sleepDays7.length).round();

    var activityMinutes7 = 0;
    var activeDays7 = 0;
    for (final r in last7Records) {
      final mins = r.totalActivityMinutes;
      if (mins > 0) {
        activityMinutes7 += mins;
        activeDays7++;
      }
    }

    // Historical highlight: longest sleep recorded across history (or last 90 days).
    ({int minutes, String dateKey})? longestSleep;
    ({double weightKg, String dateKey})? latestWeight;
    for (final r in allRecords) {
      final sleep = r.sleepMinutes;
      if (sleep != null &&
          (longestSleep == null || sleep > longestSleep.minutes)) {
        longestSleep = (minutes: sleep, dateKey: r.dateKey);
      }
      final w = r.weightKg;
      if (w != null &&
          (latestWeight == null ||
              r.dateKey.compareTo(latestWeight.dateKey) > 0)) {
        latestWeight = (weightKg: w, dateKey: r.dateKey);
      }
    }

    // Most frequent mood in the last 30 days.
    final moodCounts = <MoodLevel, int>{};
    var activeDays30 = 0;
    for (final r in last30Records) {
      if (r.mood != null) {
        moodCounts[r.mood!] = (moodCounts[r.mood!] ?? 0) + 1;
      }
      if (r.totalActivityMinutes > 0) {
        activeDays30++;
      }
    }

    MoodLevel? topMood;
    var topMoodCount = 0;
    for (final entry in moodCounts.entries) {
      if (entry.value > topMoodCount) {
        topMood = entry.key;
        topMoodCount = entry.value;
      }
    }

    return DashboardSummary(
      todayRecord: todayRecord,
      recentRecords: allRecords.take(6).toList(),
      totalEntriesCount: allRecords.length,
      last7DaysLoggedCount: last7Records.length,
      last7DaysAvgSleepMinutes: avgSleep7,
      last7DaysSleepSampleCount: sleepDays7.length,
      last7DaysTotalActivityMinutes: activityMinutes7,
      last7DaysActiveDaysCount: activeDays7,
      longestSleepRecord: longestSleep,
      mostFrequentMood30d: topMood,
      mood30dSampleCount: moodCounts.values.fold(0, (a, b) => a + b),
      activeDays30d: activeDays30,
      latestWeightRecord: latestWeight,
    );
  }
}
