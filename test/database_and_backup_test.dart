import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/shared/models/activity_type.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/food_item.dart';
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

  test('seeds starter food catalog and supports custom food CRUD', () async {
    final foods = await repo.getAllFoodItems();
    expect(foods.length, greaterThanOrEqualTo(15));
    expect(
      foods.any((f) => f.name.toLowerCase().contains('chocolate')),
      isTrue,
    );

    final custom = await repo.createFoodItem(
      name: 'Horalka',
      category: FoodCategory.sweet,
      servingLabel: '1 wafer (50 g)',
      caloriesPerServing: 270,
    );
    expect(custom.isCustom, isTrue);
    expect(custom.caloriesPerServing, 270);

    await repo.updateFoodItem(
      id: custom.id,
      name: 'Horalka peanut',
      category: FoodCategory.sweet,
      servingLabel: '1 wafer (50 g)',
      caloriesPerServing: 275,
    );
    await repo.setFoodItemArchived(custom.id, true);

    final activeFoods = await repo.getAllFoodItems(includeArchived: false);
    expect(activeFoods.any((f) => f.id == custom.id), isFalse);

    final allFoods = await repo.getAllFoodItems(includeArchived: true);
    final updated = allFoods.firstWhere((f) => f.id == custom.id);
    expect(updated.name, 'Horalka peanut');
    expect(updated.caloriesPerServing, 275);
    expect(updated.isArchived, isTrue);
  });

  test(
      'persists food logs and activity calorie estimates with net balance calculation',
      () async {
    final foods = await repo.getAllFoodItems();
    final chocolate =
        foods.firstWhere((f) => f.name.toLowerCase().contains('chocolate'));
    final now = DateTime.now();

    final record = DailyRecord(
      dateKey: '2026-12-11',
      foodLogs: [
        FoodLogItem.fromCatalog(chocolate, servings: 1.5, note: 'Snack'),
      ],
      activities: const [
        ActivityItem(
          type: ActivityType.run,
          durationMinutes: 30,
          intensity: ActivityIntensity.moderate,
          estimatedCalories: 285,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );

    await repo.saveRecord(record);

    final loaded = await repo.getRecordByDateKey('2026-12-11');
    expect(loaded, isNotNull);
    expect(loaded!.foodLogs.length, 1);
    expect(loaded.foodLogs.first.foodName, chocolate.name);
    expect(loaded.foodLogs.first.servings, 1.5);
    expect(
      loaded.totalFoodCalories,
      (chocolate.caloriesPerServing * 1.5).round(),
    );
    expect(loaded.activities.first.estimatedCalories, 285);
    expect(loaded.totalActivityCalories, 285);
    expect(
      loaded.netEstimatedCalories,
      loaded.totalFoodCalories - loaded.totalActivityCalories,
    );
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
    final customFood = await repo.createFoodItem(
      name: 'Homemade oat cookie',
      category: FoodCategory.snack,
      servingLabel: '1 cookie',
      caloriesPerServing: 130,
    );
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
          ActivityItem(
            type: ActivityType.cycle,
            durationMinutes: 50,
            estimatedCalories: 375,
          ),
        ],
        foodLogs: [
          FoodLogItem.fromCatalog(customFood, servings: 2.0),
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
    expect(
        parsed.foodItems.any((f) => f.name == 'Homemade oat cookie'), isTrue);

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
      expect(restored.activities.first.estimatedCalories, 375);
      expect(restored.foodLogs.length, 1);
      expect(restored.foodLogs.first.foodName, 'Homemade oat cookie');
      expect(restored.totalFoodCalories, 260);
      expect(restored.completedHabitIds.length, 1);

      final restoredCatalog = await repo2.getAllFoodItems();
      expect(
        restoredCatalog.any((f) => f.name == 'Homemade oat cookie'),
        isTrue,
      );
    } finally {
      await db2.close();
    }
  });

  test('remains backward-compatible with schemaVersion 1 JSON exports', () {
    const v1Json = '''
{
  "app": "daylog",
  "schemaVersion": 1,
  "exportedAt": "2026-12-01T10:00:00Z",
  "habits": [{"name": "Morning stretch", "iconKey": "stretch", "isArchived": false}],
  "entries": [
    {
      "dateKey": "2026-12-01",
      "sleepMinutes": 420,
      "activities": [{"type": "walk", "durationMinutes": 30}],
      "completedHabits": ["Morning stretch"]
    }
  ]
}
''';
    final parsed = backupService.parseJsonExport(v1Json);
    expect(parsed.schemaVersion, 1);
    expect(parsed.records.length, 1);
    expect(parsed.records.first.foodLogs, isEmpty);
    expect(parsed.records.first.activities.first.effectiveCaloriesBurned, 120);
  });

  test('rejects malformed, corrupted, wrong-version, and invalid JSON backups',
      () {
    const invalidPayloads = <String>[
      '',
      '{truncated json',
      '[]',
      '{"app":"other","schemaVersion":9,"entries":[]}',
      '{"app":"daylog","schemaVersion":0,"entries":[]}',
      '{"app":"daylog","schemaVersion":999,"entries":[]}',
      '{"app":"daylog","schemaVersion":"9","entries":[]}',
      '{"app":"daylog","schemaVersion":9,"entries":"not-a-list"}',
    ];

    for (final raw in invalidPayloads) {
      expect(
        () => backupService.parseJsonExport(raw),
        throwsA(isA<BackupFormatException>()),
        reason: 'Payload should be rejected: $raw',
      );
    }
  });

  test('failed JSON backup parse never modifies existing database records',
      () async {
    final now = DateTime.now();
    await repo.saveRecord(
      DailyRecord(
        dateKey: '2026-12-20',
        hydrationMl: 2200,
        notes: 'Must stay intact',
        createdAt: now,
        updatedAt: now,
      ),
    );

    expect(
      () => backupService.parseJsonExport('{"app":"daylog","schemaVersion":99'),
      throwsA(isA<BackupFormatException>()),
    );

    final existing = await repo.getRecordByDateKey('2026-12-20');
    expect(existing, isNotNull);
    expect(existing!.hydrationMl, 2200);
    expect(existing.notes, 'Must stay intact');
  });

  test('handles minimal valid JSON v9 backup with omitted optional lists',
      () async {
    const minimalJson = '''
{
  "app": "daylog",
  "schemaVersion": 9,
  "exportedAt": "2026-12-30T10:00:00Z",
  "entries": [
    {
      "dateKey": "2026-12-21",
      "hydrationMl": 1500
    }
  ]
}
''';
    final parsed = backupService.parseJsonExport(minimalJson);
    expect(parsed.schemaVersion, 9);
    expect(parsed.records, hasLength(1));
    expect(parsed.installedModules, isEmpty);

    await backupService.applyJsonImport(parsed, replaceExisting: false);
    final loaded = await repo.getRecordByDateKey('2026-12-21');
    expect(loaded?.hydrationMl, 1500);
  });
}
