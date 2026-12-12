import 'package:daylog/features/analytics/domain/analytics_calculator.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/food_item.dart';
import 'package:daylog/shared/models/mood_level.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AnalyticsCalculator missing-data guarantees', () {
    test('never treats unrecorded days as zero in averages or buckets', () {
      final now = DateTime(2026, 12, 10);
      final records = [
        DailyRecord(
          dateKey: '2026-12-04',
          sleepMinutes: 420, // 7h
          mood: MoodLevel.good,
          hydrationMl: 2000,
          activities: const [
            ActivityItem(type: ActivityType.walk, durationMinutes: 30),
          ],
          createdAt: now,
          updatedAt: now,
        ),
        // Dec 5, 6, 7, 8, 9 are intentionally unrecorded!
        DailyRecord(
          dateKey: '2026-12-10',
          sleepMinutes: 540, // 9h
          mood: MoodLevel.great,
          hydrationMl: 2400,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final snapshot = AnalyticsCalculator.compute(
        allRecords: records,
        activeHabits: const [],
        range: AnalyticsRange.week,
        now: now,
      );

      // Average sleep must be (420 + 540) / 2 = 480 (8h), NOT / 7!
      expect(snapshot.loggedDaysCount, 2);
      expect(snapshot.sleepDaysCount, 2);
      expect(snapshot.avgSleepMinutes, 480);
      expect(snapshot.minSleepMinutes, 420);
      expect(snapshot.maxSleepMinutes, 540);

      // Average hydration must be (2000 + 2400) / 2 = 2200, NOT / 7!
      expect(snapshot.hydrationDaysCount, 2);
      expect(snapshot.avgHydrationMl, 2200);

      // Average mood must be (4 + 5) / 2 = 4.5
      expect(snapshot.moodDaysCount, 2);
      expect(snapshot.avgMoodScore, closeTo(4.5, 0.001));

      // Activity average over active days only (30 / 1 = 30)
      expect(snapshot.activeDaysCount, 1);
      expect(snapshot.totalActivityMinutes, 30);
      expect(snapshot.avgActiveDayMinutes, 30);

      // Unrecorded days inside buckets must be null, never 0
      final missingBuckets = snapshot.buckets.where((b) => b.entryCount == 0);
      expect(missingBuckets.length, 5);
      for (final b in missingBuckets) {
        expect(b.avgSleepMinutes, isNull);
        expect(b.avgMoodScore, isNull);
        expect(b.avgHydrationMl, isNull);
        expect(b.totalActivityMinutes, isNull);
        expect(b.avgFoodCalories, isNull);
        expect(b.avgBurnedCalories, isNull);
      }
    });

    test('computes approximate energy intake and burn without zero-filling',
        () {
      final now = DateTime(2026, 12, 10);
      final records = [
        DailyRecord(
          dateKey: '2026-12-08',
          foodLogs: const [
            FoodLogItem(
              foodName: 'Dark chocolate',
              servingLabel: '1 bar (40 g)',
              servings: 1.0,
              caloriesPerServing: 220,
              totalCalories: 220,
            ),
            FoodLogItem(
              foodName: 'Sandwich',
              servingLabel: '1 medium',
              servings: 1.0,
              caloriesPerServing: 350,
              totalCalories: 350,
            ),
          ],
          activities: const [
            ActivityItem(
              type: ActivityType.walk,
              durationMinutes: 30,
              estimatedCalories: 120,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
        DailyRecord(
          dateKey: '2026-12-10',
          foodLogs: const [
            FoodLogItem(
              foodName: 'Apple',
              servingLabel: '1 medium',
              servings: 2.0,
              caloriesPerServing: 95,
              totalCalories: 190,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final snapshot = AnalyticsCalculator.compute(
        allRecords: records,
        activeHabits: const [],
        range: AnalyticsRange.week,
        now: now,
      );

      // Intake averaged strictly across the 2 days with food logs: (570 + 190) / 2 = 380
      expect(snapshot.foodDaysCount, 2);
      expect(snapshot.totalFoodCalories, 760);
      expect(snapshot.avgFoodCalories, 380);

      // Burn averaged strictly across the 1 day with activity: 120 / 1 = 120
      expect(snapshot.burnedDaysCount, 1);
      expect(snapshot.totalBurnedCalories, 120);
      expect(snapshot.avgBurnedCalories, 120);

      // Days without food/activity remain null in buckets
      final emptyFoodBuckets =
          snapshot.buckets.where((b) => b.avgFoodCalories == null);
      expect(emptyFoodBuckets.length, 5);
    });

    test('computes yearly 12-month buckets without fabricating empty months',
        () {
      final now = DateTime(2026, 12, 10);
      final records = [
        DailyRecord(
          dateKey: '2026-06-15',
          sleepMinutes: 480,
          createdAt: now,
          updatedAt: now,
        ),
        DailyRecord(
          dateKey: '2026-12-01',
          sleepMinutes: 420,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final snapshot = AnalyticsCalculator.compute(
        allRecords: records,
        activeHabits: const [],
        range: AnalyticsRange.year,
        now: now,
      );

      expect(snapshot.buckets.length, 12);
      final nonNullMonths =
          snapshot.buckets.where((b) => b.avgSleepMinutes != null).toList();
      expect(nonNullMonths.length, 2);
      expect(snapshot.avgSleepMinutes, 450);
    });
  });
}
