import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/analytics/data/weight_goal_reminder_service.dart';
import 'package:daylog/features/analytics/domain/analytics_calculator.dart';
import 'package:daylog/features/analytics/domain/weight_goal_calculator.dart';
import 'package:daylog/features/analytics/presentation/widgets/analytics_charts.dart';
import 'package:daylog/features/analytics/presentation/widgets/weight_goal_widgets.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

DailyRecord _weightRec(
  String dateKey, {
  double? weightKg,
  double? heightCm,
}) {
  final ts = DateTime.parse('${dateKey}T12:00:00');
  return DailyRecord(
    dateKey: dateKey,
    weightKg: weightKg,
    heightCm: heightCm,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('sk');
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  group('WeightGoalCalculator', () {
    final now = DateTime(2026, 6, 15);

    test('returns disabled when goal is turned off', () {
      final proj = WeightGoalCalculator.calculate(
        prefs: const UserPreferences(weightGoalEnabled: false),
        records: [_weightRec('2026-06-15', weightKg: 80)],
        now: now,
      );
      expect(proj.status, WeightGoalStatus.disabled);
      expect(proj.isActive, isFalse);
    });

    test('computes onTrack ETA when steadily losing weight with gaps', () {
      // Unlogged days between weigh-ins are cleanly skipped, never zeroed.
      // Slope = -0.1 kg/day (-0.7 kg/week); current 79.0 -> target 75.0 = 40 days.
      final records = [
        _weightRec('2026-06-05', weightKg: 80.0),
        _weightRec('2026-06-10', weightKg: 79.5),
        _weightRec('2026-06-15', weightKg: 79.0),
      ];
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.weight,
        targetWeightKg: 75.0,
      );

      final proj = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: records,
        now: now,
      );

      expect(proj.status, WeightGoalStatus.onTrack);
      expect(proj.loggedToday, isTrue);
      expect(proj.targetWeightKg, 75.0);
      expect(proj.currentWeightKg, 79.0);
      expect(proj.remainingKg, closeTo(-4.0, 0.01));
      expect(proj.weeklyRateKg, closeTo(-0.7, 0.05));
      expect(proj.estimatedDays, 40);
      expect(proj.estimatedDate, DateTime(2026, 7, 25));
    });

    test('computes onTrack ETA when steadily gaining weight', () {
      // Slope = +0.1 kg/day; current 61.0 -> target 65.0 = 40 days.
      final records = [
        _weightRec('2026-06-05', weightKg: 60.0),
        _weightRec('2026-06-10', weightKg: 60.5),
        _weightRec('2026-06-15', weightKg: 61.0),
      ];
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.weight,
        targetWeightKg: 65.0,
      );

      final proj = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: records,
        now: now,
      );

      expect(proj.status, WeightGoalStatus.onTrack);
      expect(proj.estimatedDays, 40);
      expect(proj.weeklyRateKg, closeTo(0.7, 0.05));
    });

    test('resolves BMI goal from today height or falls back to latest height',
        () {
      // Height 180 cm logged earlier (not today), target BMI 22.0 -> 71.3 kg.
      final records = [
        _weightRec('2026-05-01', heightCm: 180),
        _weightRec('2026-06-05', weightKg: 75.0),
        _weightRec('2026-06-10', weightKg: 74.5),
        _weightRec('2026-06-15', weightKg: 74.0),
      ];
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.bmi,
        targetBmi: 22.0,
      );

      final proj = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: records,
        now: now,
      );

      expect(proj.status, WeightGoalStatus.onTrack);
      expect(proj.resolvedHeightCm, 180);
      expect(proj.targetWeightKg, closeTo(71.3, 0.1));
      expect(proj.estimatedDays, closeTo(27, 2));
    });

    test('returns missingHeight for BMI goal when no height exists', () {
      final records = [
        _weightRec('2026-06-15', weightKg: 75.0),
      ];
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.bmi,
        targetBmi: 22.0,
      );

      final proj = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: records,
        now: now,
      );

      expect(proj.status, WeightGoalStatus.missingHeight);
      expect(proj.targetWeightKg, isNull);
    });

    test('returns reached when within ±0.3 kg tolerance', () {
      final records = [
        _weightRec('2026-06-15', weightKg: 75.2),
      ];
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.weight,
        targetWeightKg: 75.0,
      );

      final proj = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: records,
        now: now,
      );

      expect(proj.status, WeightGoalStatus.reached);
    });

    test('returns insufficientData when fewer than 3 weigh-ins exist', () {
      final records = [
        _weightRec('2026-06-10', weightKg: 80.0),
        _weightRec('2026-06-15', weightKg: 79.4),
      ];
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.weight,
        targetWeightKg: 75.0,
      );

      final proj = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: records,
        now: now,
      );

      expect(proj.status, WeightGoalStatus.insufficientData);
      expect(proj.sampleCount, 2);
    });

    test('returns notTrendingTowardGoal when flat or moving away', () {
      final records = [
        _weightRec('2026-06-05', weightKg: 79.0),
        _weightRec('2026-06-10', weightKg: 79.5),
        _weightRec('2026-06-15', weightKg: 80.0),
      ];
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.weight,
        targetWeightKg: 75.0,
      );

      final proj = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: records,
        now: now,
      );

      expect(proj.status, WeightGoalStatus.notTrendingTowardGoal);
      expect(proj.estimatedDays, isNull);
    });
  });

  group('WeightGoalReminderService payload & Preferences persistence', () {
    test('serializes localized summary payload with 08:00 schedule', () {
      const prefs = UserPreferences(
        language: AppLanguage.sk,
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.weight,
        targetWeightKg: 75.0,
        weightGoalNotifyEnabled: true,
        weightGoalNotifyHour: 8,
        weightGoalNotifyMinute: 0,
      );
      final now = DateTime(2026, 6, 15);
      final projection = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: [
          _weightRec('2026-06-05', weightKg: 80.0),
          _weightRec('2026-06-10', weightKg: 79.5),
          _weightRec('2026-06-15', weightKg: 79.0),
        ],
        now: now,
      );
      final payload = WeightGoalReminderService.buildSyncPayload(
        prefs: prefs,
        projection: projection,
        l10n: const AppLocalizations(Locale('sk')),
        now: now,
      );

      expect(payload['enabled'], isTrue);
      expect(payload['hour'], 8);
      expect(payload['minute'], 0);
      expect(payload['loggedDateKey'], '2026-06-15');
      expect(payload['summaryBody'], contains('40'));
      expect(payload['summaryBody'], contains('75.0 kg'));
    });

    test('persists and reloads weight goal configuration in SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(sp);
      final notifier = PreferencesNotifier(repo);

      await notifier.setWeightGoalConfig(
        enabled: true,
        goalType: WeightGoalType.bmi,
        targetWeightKg: 74.5,
        targetBmi: 22.8,
        notifyEnabled: true,
        notifyHour: 8,
        notifyMinute: 15,
      );

      final reloaded = PreferencesRepository(sp).load();
      expect(reloaded.weightGoalEnabled, isTrue);
      expect(reloaded.weightGoalType, WeightGoalType.bmi);
      expect(reloaded.targetWeightKg, 74.5);
      expect(reloaded.targetBmi, 22.8);
      expect(reloaded.weightGoalNotifyEnabled, isTrue);
      expect(reloaded.weightGoalNotifyHour, 8);
      expect(reloaded.weightGoalNotifyMinute, 15);
    });
  });

  group('WeightGoal UI widgets', () {
    testWidgets('WeightLogChart renders cleanly with dashed target line',
        (tester) async {
      final now = DateTime(2026, 6, 15);
      final records = [
        _weightRec('2026-06-10', weightKg: 80.0),
        _weightRec('2026-06-12', weightKg: 79.4),
        _weightRec('2026-06-15', weightKg: 78.8),
      ];
      final snapshot = AnalyticsCalculator.compute(
        allRecords: records,
        activeHabits: const [],
        range: AnalyticsRange.week,
        now: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: SingleChildScrollView(
              child: WeightLogChart(
                snapshot: snapshot,
                unit: WeightUnit.kg,
                targetWeightKg: 75.0,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WeightLogChart), findsOneWidget);
      expect(find.textContaining('78.8 kg'), findsOneWidget);
    });

    testWidgets('WeightGoalProjectionCard shows neutral projection details',
        (tester) async {
      final now = DateTime(2026, 6, 15);
      const prefs = UserPreferences(
        weightGoalEnabled: true,
        weightGoalType: WeightGoalType.weight,
        targetWeightKg: 75.0,
        weightGoalNotifyEnabled: true,
        weightGoalNotifyHour: 8,
        weightGoalNotifyMinute: 0,
      );
      final projection = WeightGoalCalculator.calculate(
        prefs: prefs,
        records: [
          _weightRec('2026-06-05', weightKg: 80.0),
          _weightRec('2026-06-10', weightKg: 79.5),
          _weightRec('2026-06-15', weightKg: 79.0),
        ],
        now: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: WeightGoalProjectionCard(
                projection: projection,
                prefs: prefs,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('40 days'), findsOneWidget);
      expect(find.textContaining('75.0 kg'), findsWidgets);
      expect(find.textContaining('08:00'), findsOneWidget);
    });

    testWidgets('WeightGoalSheet saves target weight and 08:00 notification',
        (tester) async {
      const channel = MethodChannel('com.daylog.daylog/med_reminders');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          if (call.method == 'requestNotificationPermission' ||
              call.method == 'hasNotificationPermission') {
            return true;
          }
          return true;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          latestHeightProvider.overrideWith((_) async => null),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () => WeightGoalSheet.show(context),
                    child: const Text('Open Goal'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Goal'));
      await tester.pumpAndSettle();

      // Enable personal goal
      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pumpAndSettle();

      // Enter target weight
      await tester.enterText(find.byType(TextField).first, '74.0');
      await tester.pumpAndSettle();

      // Enable daily offline summary notification & pick 08:00 preset
      final notifySwitch = find.byType(SwitchListTile).last;
      await tester.ensureVisible(notifySwitch);
      await tester.pumpAndSettle();
      await tester.tap(notifySwitch);
      await tester.pumpAndSettle();

      final morningChip = find.text('08:00');
      await tester.ensureVisible(morningChip);
      await tester.pumpAndSettle();
      await tester.tap(morningChip);
      await tester.pumpAndSettle();

      // Save
      final saveButton = find.widgetWithText(FilledButton, 'Save');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final saved = container.read(userPreferencesProvider);
      expect(saved.weightGoalEnabled, isTrue);
      expect(saved.weightGoalType, WeightGoalType.weight);
      expect(saved.targetWeightKg, 74.0);
      expect(saved.weightGoalNotifyEnabled, isTrue);
      expect(saved.weightGoalNotifyHour, 8);
      expect(saved.weightGoalNotifyMinute, 0);
    });
  });
}
