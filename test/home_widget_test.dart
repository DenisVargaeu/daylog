import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/widget/data/home_widget_service.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/food_item.dart';
import 'package:daylog/shared/models/mood_level.dart';
import 'package:daylog/shared/models/user_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('sk');
    await initializeDateFormatting('de');
  });

  group('HomeWidgetSnapshot', () {
    final fixedNow = DateTime(2026, 12, 14, 18, 0);

    test('renders neutral dashes when today has no record', () {
      const prefs = UserPreferences();
      final l10n = AppLocalizations(prefs.language.locale);

      final snapshot = HomeWidgetSnapshot.fromData(
        todayRecord: null,
        activeHabitsCount: 0,
        prefs: prefs,
        l10n: l10n,
        isLockEnabled: false,
        now: fixedNow,
      );

      expect(snapshot.dateKey, '2026-12-14');
      expect(snapshot.hasEntry, isFalse);
      expect(snapshot.waterMl, 0);
      expect(snapshot.waterStepMl, 250);
      expect(snapshot.waterStepLabel, '+250 ml');
      expect(snapshot.waterDoubleStepMl, 500);
      expect(snapshot.waterDoubleStepLabel, '+500 ml');
      expect(snapshot.moodScore, 0);
      expect(snapshot.moodText, '—');
      expect(snapshot.activityText, '—');
      expect(snapshot.habitsText, '—');
      expect(snapshot.intakeText, '—');
      expect(snapshot.burnText, '—');
      expect(snapshot.hideDetails, isFalse);
      expect(snapshot.labelWater, 'Water');
      expect(snapshot.labelLogToday, 'Log today');
      expect(snapshot.labelEnergyHabits, 'Energy & Habits');
    });

    test('formats populated record with energy, mood score, and fl oz unit',
        () {
      const prefs = UserPreferences(
        language: AppLanguage.sk,
        hydrationUnit: HydrationUnit.flOz,
      );
      final l10n = AppLocalizations(prefs.language.locale);
      final record = DailyRecord(
        dateKey: '2026-12-14',
        hydrationMl: 1250,
        mood: MoodLevel.good,
        activities: const [
          ActivityItem(
            type: ActivityType.cycle,
            durationMinutes: 45,
            estimatedCalories: 338,
          ),
        ],
        foodLogs: const [
          FoodLogItem(
            foodName: 'Oatmeal',
            servingLabel: '1 bowl',
            servings: 1.0,
            caloriesPerServing: 240,
            totalCalories: 240,
          ),
        ],
        completedHabitIds: const {1, 3},
        createdAt: fixedNow,
        updatedAt: fixedNow,
      );

      final snapshot = HomeWidgetSnapshot.fromData(
        todayRecord: record,
        activeHabitsCount: 4,
        prefs: prefs,
        l10n: l10n,
        isLockEnabled: false,
        now: fixedNow,
      );

      expect(snapshot.hasEntry, isTrue);
      expect(snapshot.waterMl, 1250);
      expect(snapshot.waterUnit, 'flOz');
      expect(snapshot.waterStepLabel, '+8 fl oz');
      expect(snapshot.waterDoubleStepLabel, '+16 fl oz');
      expect(snapshot.moodScore, 4);
      expect(snapshot.moodText, l10n.moodLabel(MoodLevel.good));
      expect(snapshot.moodLabel5, l10n.moodLabel(MoodLevel.great));
      expect(snapshot.activityText, '45 min');
      expect(snapshot.habitsText, '2/4');
      expect(snapshot.intakeText, '~240 kcal');
      expect(snapshot.burnText, '~338 kcal');
      expect(snapshot.labelWater, 'Voda');
      expect(snapshot.labelLogToday, 'Zapísať deň');
      expect(snapshot.labelEnergyHabits, 'Energia a zvyky');
    });

    test('masks details only when both App Lock and privacy toggle are enabled',
        () {
      const hiddenPrefs = UserPreferences(hideWidgetDetailsWhenLocked: true);
      final l10n = AppLocalizations(hiddenPrefs.language.locale);

      final unlockedSnapshot = HomeWidgetSnapshot.fromData(
        todayRecord: null,
        activeHabitsCount: 3,
        prefs: hiddenPrefs,
        l10n: l10n,
        isLockEnabled: false,
        now: fixedNow,
      );
      expect(unlockedSnapshot.hideDetails, isFalse);

      final lockedSnapshot = HomeWidgetSnapshot.fromData(
        todayRecord: null,
        activeHabitsCount: 3,
        prefs: hiddenPrefs,
        l10n: l10n,
        isLockEnabled: true,
        now: fixedNow,
      );
      expect(lockedSnapshot.hideDetails, isTrue);
    });
  });

  group('HomeWidgetService MethodChannel bridge', () {
    const channel = MethodChannel(HomeWidgetService.channelName);
    final recordedCalls = <MethodCall>[];

    setUp(() {
      recordedCalls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        recordedCalls.add(call);
        switch (call.method) {
          case 'updateWidget':
            return true;
          case 'consumePendingWater':
            return {'dateKey': '2026-12-14', 'deltaMl': 500};
          case 'consumePendingMood':
            return {'dateKey': '2026-12-14', 'moodScore': 5};
          case 'consumeLaunchRoute':
            return '/ideas';
          case 'canPinWidget':
            return true;
          case 'requestPinWidget':
            return true;
          default:
            return null;
        }
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test(
        'pushes snapshot, consumes pending water/mood & /ideas route, and pins specific widgets',
        () async {
      final service = HomeWidgetService(channel);
      final snapshot = HomeWidgetSnapshot.fromData(
        todayRecord: null,
        activeHabitsCount: 2,
        prefs: const UserPreferences(),
        l10n: AppLocalizations(AppLanguage.en.locale),
        isLockEnabled: false,
        now: DateTime(2026, 12, 14),
      );

      await service.updateWidget(snapshot);
      final pendingWater = await service.consumePendingWater();
      final pendingMood = await service.consumePendingMood();
      final route = await service.consumeLaunchRoute();
      final canPin = await service.canPinWidget();
      final pinned = await service.requestPinWidget(DaylogWidgetType.mood);

      expect(recordedCalls.map((c) => c.method), [
        'updateWidget',
        'consumePendingWater',
        'consumePendingMood',
        'consumeLaunchRoute',
        'canPinWidget',
        'requestPinWidget',
      ]);
      expect(recordedCalls.last.arguments, 'mood');
      expect(pendingWater?.dateKey, '2026-12-14');
      expect(pendingWater?.deltaMl, 500);
      expect(pendingMood?.dateKey, '2026-12-14');
      expect(pendingMood?.mood, MoodLevel.great);
      expect(route, '/ideas');
      expect(canPin, isTrue);
      expect(pinned, isTrue);
    });
  });
}
