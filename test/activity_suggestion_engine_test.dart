import 'package:daylog/features/suggestions/domain/activity_suggestion_engine.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/food_item.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 12);

  group('ActivitySuggestionEngine', () {
    test('returns empty plan when mode is off', () {
      final record = DailyRecord(
        dateKey: '2026-12-12',
        foodLogs: const [
          FoodLogItem(
            foodName: 'Dark chocolate',
            servingLabel: '1 bar (40 g)',
            servings: 1.0,
            caloriesPerServing: 220,
            totalCalories: 220,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final plan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.off,
        extraMarginKcal: 200,
      );

      expect(plan.isDisabled, isTrue);
      expect(plan.suggestions, isEmpty);
    });

    test('computes activity durations accounting for already-logged sport', () {
      final record = DailyRecord(
        dateKey: '2026-12-12',
        foodLogs: const [
          FoodLogItem(
            foodName: 'Dark chocolate',
            servingLabel: '1 bar (40 g)',
            servings: 2.0,
            caloriesPerServing: 220,
            totalCalories: 440,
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
      );

      final plan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.balance,
        extraMarginKcal: 200,
      );

      expect(plan.intakeKcal, 440);
      expect(plan.burnedKcal, 120);
      expect(plan.targetBurnKcal, 440);
      expect(plan.remainingKcal, 320);
      expect(plan.isTargetMet, isFalse);
      expect(plan.suggestions, isNotEmpty);

      // Walk (4.0 kcal/min moderate) for 320 kcal = 80 min
      final walkSuggestion =
          plan.suggestions.firstWhere((s) => s.type == ActivityType.walk);
      expect(walkSuggestion.durationMinutes, 80);
      expect(walkSuggestion.intensity, ActivityIntensity.moderate);
      expect(walkSuggestion.estimatedBurnKcal, 320);
    });

    test('adds extra margin in extra active mode', () {
      final record = DailyRecord(
        dateKey: '2026-12-12',
        foodLogs: const [
          FoodLogItem(
            foodName: 'Apple',
            servingLabel: '1 medium',
            servings: 1.0,
            caloriesPerServing: 100,
            totalCalories: 100,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final plan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.extra,
        extraMarginKcal: 200,
      );

      expect(plan.targetBurnKcal, 300);
      expect(plan.remainingKcal, 300);
      expect(plan.suggestions, isNotEmpty);
    });

    test('marks target met when already-logged activity covers target', () {
      final record = DailyRecord(
        dateKey: '2026-12-12',
        foodLogs: const [
          FoodLogItem(
            foodName: 'Dark chocolate',
            servingLabel: '1 bar (40 g)',
            servings: 1.0,
            caloriesPerServing: 220,
            totalCalories: 220,
          ),
        ],
        activities: const [
          ActivityItem(
            type: ActivityType.run,
            durationMinutes: 30,
            estimatedCalories: 285,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final plan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.balance,
        extraMarginKcal: 200,
      );

      expect(plan.remainingKcal, 0);
      expect(plan.isTargetMet, isTrue);
      expect(plan.progress, 1.0);
      expect(plan.suggestions, isEmpty);
    });

    test('respects effort intensity filter', () {
      final record = DailyRecord(
        dateKey: '2026-12-12',
        foodLogs: const [
          FoodLogItem(
            foodName: 'Sandwich',
            servingLabel: '1 medium',
            servings: 1.0,
            caloriesPerServing: 350,
            totalCalories: 350,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final vigorousPlan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.balance,
        extraMarginKcal: 200,
        intensityFilter: ActivityIntensity.vigorous,
      );
      final lightPlan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.balance,
        extraMarginKcal: 200,
        intensityFilter: ActivityIntensity.light,
      );

      final vigorousWalk = vigorousPlan.suggestions
          .firstWhere((s) => s.type == ActivityType.walk);
      final lightWalk =
          lightPlan.suggestions.firstWhere((s) => s.type == ActivityType.walk);

      expect(vigorousWalk.intensity, ActivityIntensity.vigorous);
      expect(lightWalk.intensity, ActivityIntensity.light);
      expect(vigorousWalk.durationMinutes, lessThan(lightWalk.durationMinutes));
    });

    test('scales ActivityType.estimateCalories proportionally with body weight',
        () {
      final baseline = ActivityType.run.estimateCalories(
        30,
        intensity: ActivityIntensity.moderate,
      );
      final at70 = ActivityType.run.estimateCalories(
        30,
        intensity: ActivityIntensity.moderate,
        weightKg: 70,
      );
      final at140 = ActivityType.run.estimateCalories(
        30,
        intensity: ActivityIntensity.moderate,
        weightKg: 140,
      );
      final at35 = ActivityType.run.estimateCalories(
        30,
        intensity: ActivityIntensity.moderate,
        weightKg: 35,
      );

      expect(at70, baseline);
      expect(at140, closeTo(baseline * 2, 1));
      expect(at35, closeTo(baseline / 2, 1));

      // Extreme inputs are clamped safely to [25, 250] kg
      final atMinClamp = ActivityType.walk.estimateCalories(
        60,
        weightKg: 5,
      );
      final at25 = ActivityType.walk.estimateCalories(
        60,
        weightKg: 25,
      );
      expect(atMinClamp, at25);

      final atMaxClamp = ActivityType.walk.estimateCalories(
        60,
        weightKg: 500,
      );
      final at250 = ActivityType.walk.estimateCalories(
        60,
        weightKg: 250,
      );
      expect(atMaxClamp, at250);
    });

    test('uses logged body weight to adjust suggestion durations', () {
      final record = DailyRecord(
        dateKey: '2026-12-12',
        foodLogs: const [
          FoodLogItem(
            foodName: 'Pasta bowl',
            servingLabel: '1 bowl',
            servings: 1.0,
            caloriesPerServing: 450,
            totalCalories: 450,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final heavierPlan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.balance,
        extraMarginKcal: 200,
        userWeightKg: 105,
      );
      final lighterPlan = ActivitySuggestionEngine.compute(
        todayRecord: record,
        mode: ActivitySuggestionMode.balance,
        extraMarginKcal: 200,
        userWeightKg: 50,
      );

      expect(heavierPlan.appliedWeightKg, 105);
      expect(lighterPlan.appliedWeightKg, 50);

      final heavierWalk = heavierPlan.suggestions
          .firstWhere((s) => s.type == ActivityType.walk);
      final lighterWalk = lighterPlan.suggestions
          .firstWhere((s) => s.type == ActivityType.walk);

      expect(
          heavierWalk.durationMinutes, lessThan(lighterWalk.durationMinutes));
    });
  });
}
