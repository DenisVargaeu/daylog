import 'dart:io';

import 'package:daylog/core/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('daylog_mig_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<Set<String>> listIndexNames(AppDatabase db) async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%';",
        )
        .get();
    return rows.map((r) => r.read<String>('name')).toSet();
  }

  Future<Set<String>> listTableNames(AppDatabase db) async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%';",
        )
        .get();
    return rows.map((r) => r.read<String>('name')).toSet();
  }

  Future<int> readUserVersion(AppDatabase db) async {
    final row = await db.customSelect('PRAGMA user_version;').getSingle();
    return row.read<int>('user_version');
  }

  group('AppDatabase migrations, indexes & integrity', () {
    test(
        'fresh v9 database creates all 12 tables, 9 FK indexes, and passes quick_check',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      expect(await readUserVersion(db), 9);
      expect(await db.checkIntegrity(), isTrue);

      final tables = await listTableNames(db);
      expect(
        tables,
        containsAll(<String>[
          'daily_entries',
          'activity_logs',
          'habits',
          'habit_logs',
          'food_items',
          'food_logs',
          'books',
          'book_reading_logs',
          'medication_items',
          'medication_logs',
          'caffeine_logs',
          'installed_modules',
        ]),
      );

      final indexes = await listIndexNames(db);
      expect(indexes, containsAll(AppDatabase.performanceIndexNames));
      expect(indexes.length, greaterThanOrEqualTo(9));
    });

    test('migrates real SQLite schema v1 -> v9 without data loss', () async {
      final dbFile = File(p.join(tempDir.path, 'legacy_v1.sqlite'));
      final raw = raw_sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute('''
          CREATE TABLE daily_entries (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_key TEXT NOT NULL UNIQUE,
            weight_kg REAL NULL,
            height_cm REAL NULL,
            sleep_minutes INTEGER NULL,
            sleep_quality INTEGER NULL,
            hydration_ml INTEGER NULL,
            mood_score INTEGER NULL,
            notes TEXT NULL,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE activity_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            activity_type TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            intensity INTEGER NULL,
            note TEXT NULL
          );
        ''');
        raw.execute('''
          CREATE TABLE habits (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            icon_key TEXT NOT NULL DEFAULT 'check',
            sort_order INTEGER NOT NULL DEFAULT 0,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE habit_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            habit_id INTEGER NOT NULL REFERENCES habits (id) ON DELETE CASCADE,
            completed INTEGER NOT NULL DEFAULT 1,
            UNIQUE (entry_id, habit_id)
          );
        ''');

        raw.execute('''
          INSERT INTO daily_entries (id, date_key, weight_kg, height_cm, sleep_minutes, hydration_ml, mood_score, notes)
          VALUES (1, '2026-01-15', 74.5, 180.0, 450, 2100, 4, 'Legacy v1 entry');
        ''');
        raw.execute('''
          INSERT INTO activity_logs (entry_id, activity_type, duration_minutes, intensity, note)
          VALUES (1, 'running', 35, 4, 'Morning jog');
        ''');
        raw.execute('''
          INSERT INTO habits (id, name, icon_key, sort_order)
          VALUES (1, 'Stretch', 'stretch', 0);
        ''');
        raw.execute('''
          INSERT INTO habit_logs (entry_id, habit_id, completed)
          VALUES (1, 1, 1);
        ''');
        raw.execute('PRAGMA user_version = 1;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);

      expect(await readUserVersion(db), 9);
      expect(await db.checkIntegrity(), isTrue);

      final entries = await db.select(db.dailyEntries).get();
      expect(entries, hasLength(1));
      expect(entries.first.dateKey, '2026-01-15');
      expect(entries.first.weightKg, 74.5);
      expect(entries.first.notes, 'Legacy v1 entry');
      expect(entries.first.steps, isNull);
      expect(entries.first.screenTimeMinutes, isNull);
      expect(entries.first.pulseBpm, isNull);
      expect(entries.first.dayTagsCsv, isNull);

      final acts = await db.select(db.activityLogs).get();
      expect(acts, hasLength(1));
      expect(acts.first.activityType, 'running');
      expect(acts.first.durationMinutes, 35);
      expect(acts.first.estimatedCalories, isNull);

      final habitRows = await db.select(db.habits).get();
      expect(habitRows.map((h) => h.name), contains('Stretch'));

      // Starter foods should have been seeded on v1 -> v2 step
      final foods = await db.select(db.foodItems).get();
      expect(foods, isNotEmpty);

      // All v9 tables and FK indexes exist and can be written to
      final indexes = await listIndexNames(db);
      expect(indexes, containsAll(AppDatabase.performanceIndexNames));

      await db.into(db.installedModules).insert(
            InstalledModulesCompanion.insert(
              moduleId: 'test.pack',
              name: 'Test Pack',
              version: '1.0.0',
              author: 'Daylog',
              payloadJson: '{}',
            ),
          );
      final mods = await db.select(db.installedModules).get();
      expect(mods, hasLength(1));
    });

    test(
        'migrates real SQLite schema v4 -> v9 preserving foods, books & medications',
        () async {
      final dbFile = File(p.join(tempDir.path, 'legacy_v4.sqlite'));
      final raw = raw_sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute('''
          CREATE TABLE daily_entries (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_key TEXT NOT NULL UNIQUE,
            weight_kg REAL NULL,
            height_cm REAL NULL,
            sleep_minutes INTEGER NULL,
            sleep_quality INTEGER NULL,
            hydration_ml INTEGER NULL,
            mood_score INTEGER NULL,
            notes TEXT NULL,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE activity_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            activity_type TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            intensity INTEGER NULL,
            estimated_calories INTEGER NULL,
            note TEXT NULL
          );
        ''');
        raw.execute('''
          CREATE TABLE food_items (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'snack',
            serving_label TEXT NOT NULL DEFAULT '1 serving',
            calories_per_serving INTEGER NOT NULL,
            is_custom INTEGER NOT NULL DEFAULT 1,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE food_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            food_item_id INTEGER NULL REFERENCES food_items (id) ON DELETE SET NULL,
            food_name TEXT NOT NULL,
            serving_label TEXT NOT NULL,
            servings REAL NOT NULL DEFAULT 1.0,
            calories_per_serving INTEGER NOT NULL,
            total_calories INTEGER NOT NULL,
            note TEXT NULL
          );
        ''');
        raw.execute('''
          CREATE TABLE habits (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            icon_key TEXT NOT NULL DEFAULT 'check',
            sort_order INTEGER NOT NULL DEFAULT 0,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE habit_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            habit_id INTEGER NOT NULL REFERENCES habits (id) ON DELETE CASCADE,
            completed INTEGER NOT NULL DEFAULT 1,
            UNIQUE (entry_id, habit_id)
          );
        ''');
        raw.execute('''
          CREATE TABLE books (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            total_pages INTEGER NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE book_reading_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            book_id INTEGER NOT NULL REFERENCES books (id) ON DELETE CASCADE,
            page_number INTEGER NOT NULL,
            updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            UNIQUE (entry_id, book_id)
          );
        ''');
        raw.execute('''
          CREATE TABLE medication_items (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            dosage TEXT NULL,
            schedule_times_csv TEXT NOT NULL DEFAULT '08:00',
            days_of_week_csv TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
            reminder_enabled INTEGER NOT NULL DEFAULT 1,
            reminder_minutes_before INTEGER NOT NULL DEFAULT 20,
            is_temporary INTEGER NOT NULL DEFAULT 0,
            start_date_key TEXT NULL,
            end_date_key TEXT NULL,
            notes TEXT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE medication_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            medication_id INTEGER NOT NULL REFERENCES medication_items (id) ON DELETE CASCADE,
            scheduled_time TEXT NOT NULL,
            taken_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            UNIQUE (entry_id, medication_id, scheduled_time)
          );
        ''');

        raw.execute('''
          INSERT INTO daily_entries (id, date_key, weight_kg, hydration_ml, mood_score, notes)
          VALUES (1, '2026-06-10', 76.2, 2300, 5, 'Legacy v4 entry');
        ''');
        raw.execute('''
          INSERT INTO food_items (id, name, category, serving_label, calories_per_serving)
          VALUES (1, 'Oatmeal', 'breakfast', '1 bowl', 310);
        ''');
        raw.execute('''
          INSERT INTO food_logs (entry_id, food_item_id, food_name, serving_label, servings, calories_per_serving, total_calories)
          VALUES (1, 1, 'Oatmeal', '1 bowl', 1.0, 310, 310);
        ''');
        raw.execute('''
          INSERT INTO books (id, title, total_pages)
          VALUES (1, 'Deep Work', 304);
        ''');
        raw.execute('''
          INSERT INTO book_reading_logs (entry_id, book_id, page_number)
          VALUES (1, 1, 120);
        ''');
        raw.execute('''
          INSERT INTO medication_items (id, name, dosage, schedule_times_csv)
          VALUES (1, 'Magnesium', '400 mg', '20:00');
        ''');
        raw.execute('''
          INSERT INTO medication_logs (entry_id, medication_id, scheduled_time)
          VALUES (1, 1, '20:00');
        ''');
        raw.execute('PRAGMA user_version = 4;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);

      expect(await readUserVersion(db), 9);
      expect(await db.checkIntegrity(), isTrue);

      final entry = await (db.select(db.dailyEntries)
            ..where((t) => t.dateKey.equals('2026-06-10')))
          .getSingle();
      expect(entry.weightKg, 76.2);
      expect(entry.notes, 'Legacy v4 entry');
      expect(entry.steps, isNull);
      expect(entry.screenTimeMinutes, isNull);
      expect(entry.dayTagsCsv, isNull);
      expect(entry.pulseBpm, isNull);

      expect((await db.select(db.foodLogs).get()).single.foodName, 'Oatmeal');
      expect(
          (await db.select(db.bookReadingLogs).get()).single.pageNumber, 120);
      expect(
        (await db.select(db.medicationLogs).get()).single.scheduledTime,
        '20:00',
      );

      // Post-v4 tables and columns are present and writable
      await db.into(db.caffeineLogs).insert(
            CaffeineLogsCompanion.insert(
              entryId: entry.id,
              drinkType: 'filter_coffee',
              caffeineMg: 120,
              timeOfDay: '09:00',
            ),
          );
      expect(await db.select(db.caffeineLogs).get(), hasLength(1));

      final tables = await listTableNames(db);
      expect(
          tables, containsAll(<String>['caffeine_logs', 'installed_modules']));

      final indexes = await listIndexNames(db);
      expect(indexes, containsAll(AppDatabase.performanceIndexNames));
    });

    test(
        'migrates real SQLite schema v7 -> v9 preserving steps, screen time, caffeine & tags',
        () async {
      final dbFile = File(p.join(tempDir.path, 'legacy_v7.sqlite'));
      final raw = raw_sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute('''
          CREATE TABLE daily_entries (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_key TEXT NOT NULL UNIQUE,
            weight_kg REAL NULL,
            height_cm REAL NULL,
            sleep_minutes INTEGER NULL,
            sleep_quality INTEGER NULL,
            hydration_ml INTEGER NULL,
            steps INTEGER NULL,
            screen_time_minutes INTEGER NULL,
            mood_score INTEGER NULL,
            notes TEXT NULL,
            day_tags_csv TEXT NULL,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE activity_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            activity_type TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            intensity INTEGER NULL,
            estimated_calories INTEGER NULL,
            note TEXT NULL
          );
        ''');
        raw.execute('''
          CREATE TABLE food_items (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'snack',
            serving_label TEXT NOT NULL DEFAULT '1 serving',
            calories_per_serving INTEGER NOT NULL,
            is_custom INTEGER NOT NULL DEFAULT 1,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE food_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            food_item_id INTEGER NULL REFERENCES food_items (id) ON DELETE SET NULL,
            food_name TEXT NOT NULL,
            serving_label TEXT NOT NULL,
            servings REAL NOT NULL DEFAULT 1.0,
            calories_per_serving INTEGER NOT NULL,
            total_calories INTEGER NOT NULL,
            note TEXT NULL
          );
        ''');
        raw.execute('''
          CREATE TABLE habits (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            icon_key TEXT NOT NULL DEFAULT 'check',
            sort_order INTEGER NOT NULL DEFAULT 0,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE habit_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            habit_id INTEGER NOT NULL REFERENCES habits (id) ON DELETE CASCADE,
            completed INTEGER NOT NULL DEFAULT 1,
            UNIQUE (entry_id, habit_id)
          );
        ''');
        raw.execute('''
          CREATE TABLE books (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            total_pages INTEGER NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE book_reading_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            book_id INTEGER NOT NULL REFERENCES books (id) ON DELETE CASCADE,
            page_number INTEGER NOT NULL,
            updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            UNIQUE (entry_id, book_id)
          );
        ''');
        raw.execute('''
          CREATE TABLE medication_items (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            dosage TEXT NULL,
            schedule_times_csv TEXT NOT NULL DEFAULT '08:00',
            days_of_week_csv TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
            reminder_enabled INTEGER NOT NULL DEFAULT 1,
            reminder_minutes_before INTEGER NOT NULL DEFAULT 20,
            is_temporary INTEGER NOT NULL DEFAULT 0,
            start_date_key TEXT NULL,
            end_date_key TEXT NULL,
            notes TEXT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE medication_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            medication_id INTEGER NOT NULL REFERENCES medication_items (id) ON DELETE CASCADE,
            scheduled_time TEXT NOT NULL,
            taken_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            UNIQUE (entry_id, medication_id, scheduled_time)
          );
        ''');
        raw.execute('''
          CREATE TABLE caffeine_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            drink_type TEXT NOT NULL,
            caffeine_mg INTEGER NOT NULL,
            time_of_day TEXT NOT NULL,
            note TEXT NULL
          );
        ''');

        raw.execute('''
          INSERT INTO daily_entries (id, date_key, steps, screen_time_minutes, day_tags_csv, notes)
          VALUES (1, '2026-11-20', 11200, 95, 'focus,outdoor', 'Legacy v7 entry');
        ''');
        raw.execute('''
          INSERT INTO caffeine_logs (entry_id, drink_type, caffeine_mg, time_of_day)
          VALUES (1, 'matcha', 65, '10:15');
        ''');
        raw.execute('PRAGMA user_version = 7;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);

      expect(await readUserVersion(db), 9);
      expect(await db.checkIntegrity(), isTrue);

      final entry = await (db.select(db.dailyEntries)
            ..where((t) => t.dateKey.equals('2026-11-20')))
          .getSingle();
      expect(entry.steps, 11200);
      expect(entry.screenTimeMinutes, 95);
      expect(entry.dayTagsCsv, 'focus,outdoor');
      expect(entry.pulseBpm, isNull);

      final caffeine = await db.select(db.caffeineLogs).get();
      expect(caffeine.single.drinkType, 'matcha');
      expect(caffeine.single.caffeineMg, 65);

      // v8 pulse_bpm column & v9 installed_modules table are usable after upgrade
      await (db.update(db.dailyEntries)..where((t) => t.id.equals(entry.id)))
          .write(const DailyEntriesCompanion(pulseBpm: Value(64)));
      final updated = await (db.select(db.dailyEntries)
            ..where((t) => t.id.equals(entry.id)))
          .getSingle();
      expect(updated.pulseBpm, 64);

      final indexes = await listIndexNames(db);
      expect(indexes, containsAll(AppDatabase.performanceIndexNames));
    });

    test(
        'migrates real SQLite schema v8 -> v9 preserving pulse, caffeine & tags',
        () async {
      final dbFile = File(p.join(tempDir.path, 'legacy_v8.sqlite'));
      final raw = raw_sqlite.sqlite3.open(dbFile.path);
      try {
        raw.execute('''
          CREATE TABLE daily_entries (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_key TEXT NOT NULL UNIQUE,
            weight_kg REAL NULL,
            height_cm REAL NULL,
            sleep_minutes INTEGER NULL,
            sleep_quality INTEGER NULL,
            hydration_ml INTEGER NULL,
            steps INTEGER NULL,
            screen_time_minutes INTEGER NULL,
            pulse_bpm INTEGER NULL,
            mood_score INTEGER NULL,
            notes TEXT NULL,
            day_tags_csv TEXT NULL,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE activity_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            activity_type TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            intensity INTEGER NULL,
            estimated_calories INTEGER NULL,
            note TEXT NULL
          );
        ''');
        raw.execute('''
          CREATE TABLE food_items (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'snack',
            serving_label TEXT NOT NULL DEFAULT '1 serving',
            calories_per_serving INTEGER NOT NULL,
            is_custom INTEGER NOT NULL DEFAULT 1,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE food_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            food_item_id INTEGER NULL REFERENCES food_items (id) ON DELETE SET NULL,
            food_name TEXT NOT NULL,
            serving_label TEXT NOT NULL,
            servings REAL NOT NULL DEFAULT 1.0,
            calories_per_serving INTEGER NOT NULL,
            total_calories INTEGER NOT NULL,
            note TEXT NULL
          );
        ''');
        raw.execute('''
          CREATE TABLE habits (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            icon_key TEXT NOT NULL DEFAULT 'check',
            sort_order INTEGER NOT NULL DEFAULT 0,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE habit_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            habit_id INTEGER NOT NULL REFERENCES habits (id) ON DELETE CASCADE,
            completed INTEGER NOT NULL DEFAULT 1,
            UNIQUE (entry_id, habit_id)
          );
        ''');
        raw.execute('''
          CREATE TABLE books (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            total_pages INTEGER NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE book_reading_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            book_id INTEGER NOT NULL REFERENCES books (id) ON DELETE CASCADE,
            page_number INTEGER NOT NULL,
            updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            UNIQUE (entry_id, book_id)
          );
        ''');
        raw.execute('''
          CREATE TABLE medication_items (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            dosage TEXT NULL,
            schedule_times_csv TEXT NOT NULL DEFAULT '08:00',
            days_of_week_csv TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
            reminder_enabled INTEGER NOT NULL DEFAULT 1,
            reminder_minutes_before INTEGER NOT NULL DEFAULT 20,
            is_temporary INTEGER NOT NULL DEFAULT 0,
            start_date_key TEXT NULL,
            end_date_key TEXT NULL,
            notes TEXT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
          );
        ''');
        raw.execute('''
          CREATE TABLE medication_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            medication_id INTEGER NOT NULL REFERENCES medication_items (id) ON DELETE CASCADE,
            scheduled_time TEXT NOT NULL,
            taken_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            UNIQUE (entry_id, medication_id, scheduled_time)
          );
        ''');
        raw.execute('''
          CREATE TABLE caffeine_logs (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entry_id INTEGER NOT NULL REFERENCES daily_entries (id) ON DELETE CASCADE,
            drink_type TEXT NOT NULL,
            caffeine_mg INTEGER NOT NULL,
            time_of_day TEXT NOT NULL,
            note TEXT NULL
          );
        ''');

        raw.execute('''
          INSERT INTO daily_entries (id, date_key, steps, screen_time_minutes, pulse_bpm, day_tags_csv)
          VALUES (1, '2026-12-29', 9450, 140, 62, 'gym,sunny');
        ''');
        raw.execute('''
          INSERT INTO caffeine_logs (entry_id, drink_type, caffeine_mg, time_of_day)
          VALUES (1, 'espresso', 75, '08:30');
        ''');
        raw.execute('PRAGMA user_version = 8;');
      } finally {
        raw.close();
      }

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);

      expect(await readUserVersion(db), 9);
      expect(await db.checkIntegrity(), isTrue);

      final entry = await (db.select(db.dailyEntries)
            ..where((t) => t.dateKey.equals('2026-12-29')))
          .getSingle();
      expect(entry.steps, 9450);
      expect(entry.screenTimeMinutes, 140);
      expect(entry.pulseBpm, 62);
      expect(entry.dayTagsCsv, 'gym,sunny');

      final caffeine = await db.select(db.caffeineLogs).get();
      expect(caffeine, hasLength(1));
      expect(caffeine.first.drinkType, 'espresso');
      expect(caffeine.first.caffeineMg, 75);

      // Foreign key cascade delete works cleanly after upgrade
      await (db.delete(db.dailyEntries)..where((t) => t.id.equals(entry.id)))
          .go();
      expect(await db.select(db.caffeineLogs).get(), isEmpty);

      final indexes = await listIndexNames(db);
      expect(indexes, containsAll(AppDatabase.performanceIndexNames));
    });
  });
}
