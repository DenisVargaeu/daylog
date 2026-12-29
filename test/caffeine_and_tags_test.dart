import 'package:daylog/app/daylog_app.dart';
import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/core/database/database_provider.dart';
import 'package:daylog/core/utils/date_utils.dart';
import 'package:daylog/features/analytics/domain/analytics_calculator.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/features/settings/data/preferences_repository.dart';
import 'package:daylog/shared/models/caffeine_and_tags.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  group('Caffeine & Day Tags persistence and JSON v7 backup', () {
    test(
        'persists caffeine logs and day tags in SQLite and round-trips JSON v7',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = JournalRepository(db);
      final backup = BackupService(db, repo);

      await repo.addCaffeineLog(
        '2026-12-28',
        const CaffeineLogItem(
          drinkType: CaffeineDrinkType.espresso,
          caffeineMg: 65,
          timeOfDay: '08:15',
        ),
      );
      await repo.addCaffeineLog(
        '2026-12-28',
        const CaffeineLogItem(
          drinkType: CaffeineDrinkType.matcha,
          caffeineMg: 70,
          timeOfDay: '15:30',
          note: 'Afternoon iced matcha',
        ),
      );
      await repo.setDayTags('2026-12-28', const [
        'focused',
        'outdoors',
        'Allergy',
        'focused', // duplicate should normalize away
      ]);

      final saved = await repo.getRecordByDateKey('2026-12-28');
      expect(saved, isNotNull);
      expect(saved!.caffeineLogs.length, 2);
      expect(saved.totalCaffeineMg, 135);
      expect(saved.latestCaffeineLog?.timeOfDay, '15:30');
      expect(saved.hasLateCaffeine, isTrue);
      expect(saved.dayTags, const ['focused', 'outdoors', 'Allergy']);

      // Export JSON v7 and import into a fresh in-memory database
      final exported = await backup.buildJsonExport();
      final db2 = AppDatabase(NativeDatabase.memory());
      final repo2 = JournalRepository(db2);
      final backup2 = BackupService(db2, repo2);

      final parsed = backup2.parseJsonExport(exported);
      expect(parsed.schemaVersion, BackupService.currentExportVersion);
      await backup2.applyJsonImport(parsed, replaceExisting: true);

      final restored = await repo2.getRecordByDateKey('2026-12-28');
      expect(restored, isNotNull);
      expect(restored!.caffeineLogs.length, 2);
      expect(restored.totalCaffeineMg, 135);
      expect(restored.caffeineLogs[1].note, 'Afternoon iced matcha');
      expect(restored.dayTags, const ['focused', 'outdoors', 'Allergy']);

      await db.close();
      await db2.close();
    });

    test('computes caffeine vs. sleep comparison and tag breakdown honestly',
        () {
      final now = DateTime(2026, 12, 28);
      final records = [
        // Day 1: late caffeine at 16:00 + 6h sleep
        DailyRecord(
          dateKey: '2026-12-28',
          sleepMinutes: 360,
          caffeineLogs: const [
            CaffeineLogItem(
              drinkType: CaffeineDrinkType.coffee,
              caffeineMg: 95,
              timeOfDay: '09:00',
            ),
            CaffeineLogItem(
              drinkType: CaffeineDrinkType.energyDrink,
              caffeineMg: 115,
              timeOfDay: '16:00',
            ),
          ],
          dayTags: const ['headache', 'stressed'],
          createdAt: now,
          updatedAt: now,
        ),
        // Day 2: morning coffee only (08:30) + 8h sleep
        DailyRecord(
          dateKey: '2026-12-27',
          sleepMinutes: 480,
          caffeineLogs: const [
            CaffeineLogItem(
              drinkType: CaffeineDrinkType.espresso,
              caffeineMg: 65,
              timeOfDay: '08:30',
            ),
          ],
          dayTags: const ['focused', 'outdoors'],
          createdAt: now,
          updatedAt: now,
        ),
        // Day 3: no caffeine + 8h 20m sleep + focused
        DailyRecord(
          dateKey: '2026-12-26',
          sleepMinutes: 500,
          dayTags: const ['focused'],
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

      // Average caffeine only across the 2 days with caffeine logged: (210 + 65)/2 = 138
      expect(snapshot.caffeineDaysCount, 2);
      expect(snapshot.totalCaffeineDrinks, 3);
      expect(snapshot.avgCaffeineMg, 138);
      expect(snapshot.lateCaffeineDaysCount, 1);

      // Sleep comparison: late caffeine day (360 min) vs other 2 sleep days (490 min)
      expect(snapshot.avgSleepWithLateCaffeineMinutes, 360);
      expect(snapshot.lateCaffeineSleepDays, 1);
      expect(snapshot.avgSleepWithoutLateCaffeineMinutes, 490);
      expect(snapshot.noLateCaffeineSleepDays, 2);

      // Tag breakdown sorted descending
      expect(snapshot.tagBreakdown.first.tagKey, 'focused');
      expect(snapshot.tagBreakdown.first.count, 2);
    });
  });

  testWidgets(
      'logs 1-tap caffeine & day tags in Journal and filters by tag in History',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'daylog_setup_completed': true});
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DaylogApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Go to Journal
    await tester.tap(find.text('Add to journal'));
    await tester.pumpAndSettle();

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );

    // Tap "Headache" day tag
    final headacheChip = find.widgetWithText(FilterChip, 'Headache');
    await tester.scrollUntilVisible(
      headacheChip,
      250,
      scrollable: verticalScrollable.last,
    );
    await tester.ensureVisible(headacheChip);
    await tester.pumpAndSettle();
    await tester.tap(headacheChip);
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);

    // Tap 1-tap Espresso caffeine chip
    final espressoChip = find.widgetWithText(ActionChip, 'Espresso · 65 mg');
    await tester.scrollUntilVisible(
      espressoChip,
      250,
      scrollable: verticalScrollable.last,
    );
    await tester.ensureVisible(espressoChip);
    await tester.pumpAndSettle();
    await tester.tap(espressoChip);
    await tester.pumpAndSettle();
    expect(find.textContaining('~65 mg'), findsAtLeastNWidgets(1));

    // Switch to History -> All entries and verify tag filter chip works
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All entries'));
    await tester.pumpAndSettle();

    expect(find.text('Headache (1)'), findsOneWidget);
    await tester.tap(find.text('Headache (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('~65 mg'), findsAtLeastNWidgets(1));

    // Verify record persisted cleanly in DB
    final todayKey = DaylogDateUtils.toDateKey(DaylogDateUtils.today());
    final saved = await JournalRepository(db).getRecordByDateKey(todayKey);
    expect(saved?.totalCaffeineMg, 65);
    expect(saved?.dayTags, contains('headache'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => db.close());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
