import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Primary daily journal record, uniquely keyed by local calendar date (`YYYY-MM-DD`).
class DailyEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get dateKey => text().withLength(min: 10, max: 10).unique()();
  RealColumn get weightKg => real().nullable()();
  RealColumn get heightCm => real().nullable()();
  IntColumn get sleepMinutes => integer().nullable()();
  IntColumn get sleepQuality => integer().nullable()();
  IntColumn get hydrationMl => integer().nullable()();
  IntColumn get moodScore => integer().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Physical activities logged for a specific daily entry (0..N per day).
class ActivityLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(
        DailyEntries,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get activityType => text().withLength(min: 1, max: 32)();
  IntColumn get durationMinutes => integer()();
  IntColumn get intensity => integer().nullable()();
  TextColumn get note => text().nullable()();
}

/// User-customizable daily habits.
class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 64)();
  TextColumn get iconKey =>
      text().withLength(min: 1, max: 32).withDefault(const Constant('check'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Completion links between a daily entry and a habit.
class HabitLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(
        DailyEntries,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get habitId => integer().references(
        Habits,
        #id,
        onDelete: KeyAction.cascade,
      )();
  BoolColumn get completed => boolean().withDefault(const Constant(true))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {entryId, habitId},
      ];
}

@DriftDatabase(tables: [DailyEntries, ActivityLogs, Habits, HabitLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// Canonical file name for the SQLite database inside application documents.
  static const String databaseFileName = 'daylog.sqlite';

  static Future<File> getDatabaseFile() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return File(p.join(docsDir.path, databaseFileName));
  }

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final file = await getDatabaseFile();
      return NativeDatabase.createInBackground(file);
    });
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedStarterHabits();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Future schema migrations go here, version by version.
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  Future<void> _seedStarterHabits() async {
    final existing = await select(habits).get();
    if (existing.isNotEmpty) return;

    const starterHabits = [
      ('Morning stretch', 'stretch', 0),
      ('Time outdoors', 'walk', 1),
      ('Read a few pages', 'book', 2),
      ('Mindful pause', 'mindful', 3),
      ('Screen-free wind-down', 'moon', 4),
    ];

    await batch((b) {
      b.insertAll(
        habits,
        [
          for (final item in starterHabits)
            HabitsCompanion.insert(
              name: item.$1,
              iconKey: Value(item.$2),
              sortOrder: Value(item.$3),
            ),
        ],
      );
    });
  }

  /// Creates a consistent, self-contained SQLite backup copy at [destinationPath].
  /// Uses `VACUUM INTO` so WAL changes are cleanly flushed into a standalone file.
  Future<void> createBackupFile(String destinationPath) async {
    final destFile = File(destinationPath);
    if (await destFile.exists()) {
      await destFile.delete();
    }
    final escapedPath = destinationPath.replaceAll("'", "''");
    await customStatement("VACUUM INTO '$escapedPath'");
  }
}
