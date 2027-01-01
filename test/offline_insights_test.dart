import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/analytics/domain/insights_calculator.dart';
import 'package:daylog/features/analytics/presentation/widgets/insights_section.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/caffeine_and_tags.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/mood_level.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

DailyRecord _day(
  int dayNum, {
  int? steps,
  int? sleepMinutes,
  int? screenTimeMinutes,
  int? pulseBpm,
  MoodLevel? mood,
  List<CaffeineLogItem> caffeine = const [],
  List<ActivityItem> activities = const [],
  List<String> tags = const [],
}) {
  final ts = DateTime(2026, 12, dayNum);
  final key = '2026-12-${dayNum.toString().padLeft(2, '0')}';
  return DailyRecord(
    dateKey: key,
    steps: steps,
    sleepMinutes: sleepMinutes,
    screenTimeMinutes: screenTimeMinutes,
    pulseBpm: pulseBpm,
    mood: mood,
    caffeineLogs: caffeine,
    activities: activities,
    dayTags: tags,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  group('OfflineInsightsCalculator', () {
    test(
        'returns no insights when fewer than 3 days per group (missing-data safe)',
        () {
      final records = [
        _day(1, steps: 10000, mood: MoodLevel.great),
        _day(2, steps: 9500, mood: MoodLevel.good),
        _day(3, steps: 3000, mood: MoodLevel.low),
        // Missing steps / null days must never be treated as 0
        _day(4, mood: MoodLevel.low),
        _day(5, mood: MoodLevel.low),
      ];

      final snapshot = OfflineInsightsCalculator.calculate(
        records: records,
        prefs: const UserPreferences(),
      );
      expect(snapshot.hasInsights, isFalse);
      expect(snapshot.analyzedDaysCount, 5);
    });

    test(
        'detects steps->mood, late caffeine->sleep, breathing->pulse & top Day Tag patterns',
        () {
      final records = [
        // 4 active high-step, no-late-caffeine, breathing + sauna days
        for (var d = 1; d <= 4; d++)
          _day(
            d,
            steps: 10500,
            sleepMinutes: 480,
            screenTimeMinutes: 110,
            pulseBpm: 58,
            mood: MoodLevel.great,
            activities: const [
              ActivityItem(type: ActivityType.breathing, durationMinutes: 10),
            ],
            tags: const ['sauna', 'breathing'],
          ),
        // 4 low-step, late-caffeine (17:00), high-screen-time days
        for (var d = 5; d <= 8; d++)
          _day(
            d,
            steps: 3200,
            sleepMinutes: 390,
            screenTimeMinutes: 260,
            pulseBpm: 68,
            mood: MoodLevel.low,
            caffeine: const [
              CaffeineLogItem(
                drinkType: CaffeineDrinkType.espresso,
                caffeineMg: 75,
                timeOfDay: '17:00',
              ),
            ],
          ),
      ];

      final snapshot = OfflineInsightsCalculator.calculate(
        records: records,
        prefs: const UserPreferences(targetDailySteps: 8000),
        maxInsights: 10,
      );

      expect(snapshot.hasInsights, isTrue);

      final stepsMood = snapshot.insights
          .firstWhere((i) => i.kind == PersonalInsightKind.stepsMood);
      expect(stepsMood.groupACount, 4);
      expect(stepsMood.groupBCount, 4);
      expect(stepsMood.delta, closeTo(3.0, 0.01));

      final caffSleep = snapshot.insights
          .firstWhere((i) => i.kind == PersonalInsightKind.lateCaffeineSleep);
      expect(caffSleep.delta, closeTo(-90.0, 0.01));

      final breathPulse = snapshot.insights
          .firstWhere((i) => i.kind == PersonalInsightKind.breathingPulse);
      expect(breathPulse.delta, closeTo(-10.0, 0.01));

      final tagSleep = snapshot.insights
          .firstWhere((i) => i.kind == PersonalInsightKind.tagSleep);
      expect(tagSleep.tagName, 'sauna');
      expect(tagSleep.delta, closeTo(90.0, 0.01));
    });
  });

  group('OfflineInsightsCard widget', () {
    testWidgets('renders calm empty state and populated correlations cleanly',
        (tester) async {
      final populated = OfflineInsightsCalculator.calculate(
        records: [
          for (var d = 1; d <= 3; d++)
            _day(d, steps: 9500, mood: MoodLevel.great),
          for (var d = 4; d <= 6; d++)
            _day(d, steps: 2500, mood: MoodLevel.low),
        ],
        prefs: const UserPreferences(targetDailySteps: 8000),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('sk'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: SingleChildScrollView(
              child: OfflineInsightsCard(
                snapshot: populated,
                prefs: const UserPreferences(targetDailySteps: 8000),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vzory a korelácie'), findsOneWidget);
      expect(find.textContaining('Nálada v dňoch'), findsOneWidget);
      expect(find.textContaining('+3.0'), findsOneWidget);
    });
  });
}
