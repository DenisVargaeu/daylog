import 'package:daylog/core/l10n/app_localizations.dart';
import 'package:daylog/features/widget/data/home_widget_service.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/daily_record.dart';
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
    final fixedNow = DateTime(2026, 12, 13, 15, 0);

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

      expect(snapshot.dateKey, '2026-12-13');
      expect(snapshot.hasEntry, isFalse);
      expect(snapshot.waterMl, 0);
      expect(snapshot.waterStepMl, 250);
      expect(snapshot.waterStepLabel, '+250 ml');
      expect(snapshot.moodText, '—');
      expect(snapshot.activityText, '—');
      expect(snapshot.habitsText, '—');
      expect(snapshot.hideDetails, isFalse);
      expect(snapshot.labelWater, 'Water');
      expect(snapshot.labelLogToday, 'Log today');
    });

    test('formats populated record with localized labels and fl oz unit', () {
      const prefs = UserPreferences(
        language: AppLanguage.sk,
        hydrationUnit: HydrationUnit.flOz,
      );
      final l10n = AppLocalizations(prefs.language.locale);
      final record = DailyRecord(
        dateKey: '2026-12-13',
        hydrationMl: 1250,
        mood: MoodLevel.good,
        activities: const [
          ActivityItem(
            type: ActivityType.cycle,
            durationMinutes: 45,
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
      expect(snapshot.moodText, l10n.moodLabel(MoodLevel.good));
      expect(snapshot.activityText, '45 min');
      expect(snapshot.habitsText, '2/4');
      expect(snapshot.labelWater, 'Voda');
      expect(snapshot.labelLogToday, 'Zapísať deň');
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
            return {'dateKey': '2026-12-13', 'deltaMl': 500};
          case 'consumeLaunchRoute':
            return '/journal';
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

    test('pushes snapshot and consumes pending water & launch route', () async {
      final service = HomeWidgetService(channel);
      final snapshot = HomeWidgetSnapshot.fromData(
        todayRecord: null,
        activeHabitsCount: 2,
        prefs: const UserPreferences(),
        l10n: AppLocalizations(AppLanguage.en.locale),
        isLockEnabled: false,
        now: DateTime(2026, 12, 13),
      );

      await service.updateWidget(snapshot);
      final pending = await service.consumePendingWater();
      final route = await service.consumeLaunchRoute();
      final canPin = await service.canPinWidget();
      final pinned = await service.requestPinWidget();

      expect(recordedCalls.map((c) => c.method), [
        'updateWidget',
        'consumePendingWater',
        'consumeLaunchRoute',
        'canPinWidget',
        'requestPinWidget',
      ]);
      expect(pending?.dateKey, '2026-12-13');
      expect(pending?.deltaMl, 500);
      expect(route, '/journal');
      expect(canPin, isTrue);
      expect(pinned, isTrue);
    });
  });
}
