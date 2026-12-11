import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/mood_level.dart';
import 'package:daylog/shared/models/sleep_quality.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late JournalRepository repo;
  late BackupService backupService;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    repo = JournalRepository(db);
    backupService = BackupService(db, repo);
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds starter habits on first database creation', () async {
    final habits = await repo.getAllHabits();
    expect(habits.length, greaterThanOrEqualTo(4));
    expect(habits.every((h) => !h.isArchived), isTrue);
  });

  test(
      'saves, reads, updates, and deletes daily records with activities & habits',
      () async {
    final habits = await repo.getAllHabits();
    final habitId = habits.first.id;
    final now = DateTime.now();

    final record = DailyRecord(
      dateKey: '2026-12-09',
      weightKg: 71.4,
      heightCm: 176.0,
      sleepMinutes: 465,
      sleepQuality: SleepQuality.good,
      hydrationMl: 2100,
      mood: MoodLevel.good,
      notes: 'Calm day with a long walk.',
      activities: const [
        ActivityItem(
          type: ActivityType.walk,
          durationMinutes: 40,
          intensity: ActivityIntensity.moderate,
          note: 'Riverside trail',
        ),
      ],
      completedHabitIds: {habitId},
      createdAt: now,
      updatedAt: now,
    );

    await repo.saveRecord(record);

    final loaded = await repo.getRecordByDateKey('2026-12-09');
    expect(loaded, isNotNull);
    expect(loaded!.sleepMinutes, 465);
    expect(loaded.sleepQuality, SleepQuality.good);
    expect(loaded.mood, MoodLevel.good);
    expect(loaded.hydrationMl, 2100);
    expect(loaded.weightKg, 71.4);
    expect(loaded.heightCm, 176.0);
    expect(loaded.activities.length, 1);
    expect(loaded.activities.first.type, ActivityType.walk);
    expect(loaded.completedHabitIds, contains(habitId));

    // Update entry
    await repo.saveRecord(
      loaded.copyWith(
        sleepMinutes: 495,
        mood: MoodLevel.great,
        activities: const [],
      ),
    );
    final updated = await repo.getRecordByDateKey('2026-12-09');
    expect(updated!.sleepMinutes, 495);
    expect(updated.mood, MoodLevel.great);
    expect(updated.activities, isEmpty);

    // Delete entry
    await repo.deleteRecordByDateKey('2026-12-09');
    expect(await repo.getRecordByDateKey('2026-12-09'), isNull);
  });

  test('rejects invalid record fields before writing', () async {
    final now = DateTime.now();
    final invalid = DailyRecord(
      dateKey: '2026-12-10',
      weightKg: 999,
      createdAt: now,
      updatedAt: now,
    );

    await expectLater(
      repo.saveRecord(invalid),
      throwsA(isA<JournalValidationException>()),
    );
  });

  test('quick hydration increment creates and increments entry', () async {
    await repo.addHydration('2026-12-10', 250);
    await repo.addHydration('2026-12-10', 500);

    final record = await repo.getRecordByDateKey('2026-12-10');
    expect(record, isNotNull);
    expect(record!.hydrationMl, 750);
  });

  test('JSON export and import round-trips all data cleanly', () async {
    final habits = await repo.getAllHabits();
    final now = DateTime.now();

    await repo.saveRecord(
      DailyRecord(
        dateKey: '2026-12-08',
        sleepMinutes: 450,
        sleepQuality: SleepQuality.restorative,
        hydrationMl: 1800,
        mood: MoodLevel.great,
        notes: 'Export roundtrip test',
        activities: const [
          ActivityItem(type: ActivityType.cycle, durationMinutes: 50),
        ],
        completedHabitIds: {habits.first.id},
        createdAt: now,
        updatedAt: now,
      ),
    );

    final exportedJson = await backupService.buildJsonExport();
    final parsed = backupService.parseJsonExport(exportedJson);
    expect(parsed.records.length, 1);
    expect(parsed.records.first.dateKey, '2026-12-08');

    // Import into a brand new empty database
    final db2 = AppDatabase(NativeDatabase.memory());
    final repo2 = JournalRepository(db2);
    final backup2 = BackupService(db2, repo2);
    try {
      await backup2.applyJsonImport(parsed, replaceExisting: true);
      final restored = await repo2.getRecordByDateKey('2026-12-08');
      expect(restored, isNotNull);
      expect(restored!.sleepMinutes, 450);
      expect(restored.mood, MoodLevel.great);
      expect(restored.activities.length, 1);
      expect(restored.activities.first.type, ActivityType.cycle);
      expect(restored.completedHabitIds.length, 1);
    } finally {
      await db2.close();
    }
  });

  test('rejects malformed JSON backup cleanly', () {
    expect(
      () => backupService.parseJsonExport('{"app":"other","entries":[]}'),
      throwsA(isA<BackupFormatException>()),
    );
  });
}
