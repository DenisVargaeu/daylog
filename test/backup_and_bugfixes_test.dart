import 'dart:io';

import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/food_item.dart';
import 'package:daylog/shared/models/mood_level.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('v2.0.0 Regression & Data Integrity Tests', () {
    test('setMood creates and updates mood without clobbering existing metrics',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = JournalRepository(db);

      await repo.addHydration('2026-12-13', 750);
      await repo.setMood('2026-12-13', MoodLevel.good);

      final record = await repo.getRecordByDateKey('2026-12-13');
      expect(record, isNotNull);
      expect(record!.hydrationMl, 750);
      expect(record.mood, MoodLevel.good);

      await repo.setMood('2026-12-13', MoodLevel.great);
      final updated = await repo.getRecordByDateKey('2026-12-13');
      expect(updated!.hydrationMl, 750);
      expect(updated.mood, MoodLevel.great);
    });

    test('JSON v2 export and import round-trips food logs, activities & habits',
        () async {
      final sourceDb = AppDatabase(NativeDatabase.memory());
      final targetDb = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        await sourceDb.close();
        await targetDb.close();
      });

      final sourceRepo = JournalRepository(sourceDb);
      final sourceBackup = BackupService(sourceDb, sourceRepo);
      final now = DateTime(2026, 12, 13, 10, 0);

      final customHabitId = await sourceRepo.createHabit(
        name: 'Evening walk',
        iconKey: 'walk',
      );
      await sourceRepo.createFoodItem(
        name: 'Homemade oat bar',
        category: FoodCategory.snack,
        servingLabel: '1 bar',
        caloriesPerServing: 185,
      );

      await sourceRepo.saveRecord(
        DailyRecord(
          dateKey: '2026-12-13',
          weightKg: 68.5,
          hydrationMl: 1750,
          mood: MoodLevel.great,
          notes: 'Great energy all day',
          activities: const [
            ActivityItem(
              type: ActivityType.cycle,
              durationMinutes: 40,
              intensity: ActivityIntensity.moderate,
              estimatedCalories: 295,
            ),
          ],
          foodLogs: const [
            FoodLogItem(
              foodName: 'Homemade oat bar',
              servingLabel: '1 bar',
              servings: 2.0,
              caloriesPerServing: 185,
              totalCalories: 370,
            ),
          ],
          completedHabitIds: {customHabitId},
          createdAt: now,
          updatedAt: now,
        ),
      );

      final jsonString = await sourceBackup.buildJsonExport();

      final targetRepo = JournalRepository(targetDb);
      final targetBackup = BackupService(targetDb, targetRepo);
      final parsed = targetBackup.parseJsonExport(jsonString);
      await targetBackup.applyJsonImport(parsed, replaceExisting: true);

      final restoredRecord = await targetRepo.getRecordByDateKey('2026-12-13');
      expect(restoredRecord, isNotNull);
      expect(restoredRecord!.weightKg, 68.5);
      expect(restoredRecord.hydrationMl, 1750);
      expect(restoredRecord.mood, MoodLevel.great);
      expect(restoredRecord.notes, 'Great energy all day');
      expect(restoredRecord.activities.single.estimatedCalories, 295);
      expect(restoredRecord.foodLogs.single.foodName, 'Homemade oat bar');
      expect(restoredRecord.foodLogs.single.totalCalories, 370);
      expect(restoredRecord.completedHabitIds.length, 1);

      final restoredFoods = await targetRepo.getAllFoodItems();
      expect(
        restoredFoods.any((f) => f.name == 'Homemade oat bar'),
        isTrue,
      );
    });

    test('validateSqliteBackupFile rejects non-SQLite files cleanly', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final service = BackupService(db, JournalRepository(db));

      final tempDir = await Directory.systemTemp.createTemp('daylog_test_');
      addTearDown(() => tempDir.delete(recursive: true));
      final bogusFile = File('${tempDir.path}/not_a_db.sqlite');
      await bogusFile.writeAsString('this is definitely not sqlite');

      expect(
        () => service.validateSqliteBackupFile(bogusFile),
        throwsA(isA<BackupFormatException>()),
      );
    });
  });
}
