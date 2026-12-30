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
  IntColumn get steps => integer().nullable()();
  IntColumn get screenTimeMinutes => integer().nullable()();
  IntColumn get pulseBpm => integer().nullable()();
  IntColumn get moodScore => integer().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get dayTagsCsv => text().nullable()();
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
  IntColumn get estimatedCalories => integer().nullable()();
  TextColumn get note => text().nullable()();
}

/// Offline catalog of everyday foods and snacks (seeded + user-customizable).
///
/// All calorie values are rough reference estimates and never medical advice.
class FoodItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get category =>
      text().withLength(min: 1, max: 24).withDefault(const Constant('snack'))();
  TextColumn get servingLabel => text()
      .withLength(min: 1, max: 48)
      .withDefault(const Constant('1 serving'))();
  IntColumn get caloriesPerServing => integer()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(true))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Foods and snacks logged for a specific daily entry (0..N per day).
class FoodLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(
        DailyEntries,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get foodItemId => integer()
      .nullable()
      .references(FoodItems, #id, onDelete: KeyAction.setNull)();
  TextColumn get foodName => text().withLength(min: 1, max: 80)();
  TextColumn get servingLabel => text().withLength(min: 1, max: 48)();
  RealColumn get servings => real().withDefault(const Constant(1.0))();
  IntColumn get caloriesPerServing => integer()();
  IntColumn get totalCalories => integer()();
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

/// User-created books tracked for daily reading progress.
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 100)();
  IntColumn get totalPages => integer()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Daily reading progress log recording which page a user reached on a given day.
class BookReadingLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(
        DailyEntries,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get bookId => integer().references(
        Books,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get pageNumber => integer()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {entryId, bookId},
      ];
}

/// User-configured medications and supplements with optional schedule,
/// pre-dose offline reminders, and temporary course mode (e.g. illness).
class MedicationItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get dosage => text().nullable()();
  TextColumn get scheduleTimesCsv =>
      text().withDefault(const Constant('08:00'))();
  TextColumn get daysOfWeekCsv =>
      text().withDefault(const Constant('1,2,3,4,5,6,7'))();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get reminderMinutesBefore =>
      integer().withDefault(const Constant(20))();
  BoolColumn get isTemporary => boolean().withDefault(const Constant(false))();
  TextColumn get startDateKey => text().nullable()();
  TextColumn get endDateKey => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Daily medication/supplement dose check-off linked to a daily entry and slot.
class MedicationLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(
        DailyEntries,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get medicationId => integer().references(
        MedicationItems,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get scheduledTime => text().withLength(min: 5, max: 5)();
  DateTimeColumn get takenAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {entryId, medicationId, scheduledTime},
      ];
}

/// Caffeinated beverages logged for a specific daily entry (0..N per day).
class CaffeineLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(
        DailyEntries,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get drinkType => text().withLength(min: 1, max: 24)();
  IntColumn get caffeineMg => integer()();
  TextColumn get timeOfDay => text().withLength(min: 5, max: 5)();
  TextColumn get note => text().nullable()();
}

/// Offline community / official `.dlmod` extension packs extending Daylog's
/// food, sport, habit, caffeine drink, and day tag catalogs locally.
class InstalledModules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get moduleId => text().withLength(min: 2, max: 64).unique()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get version => text().withLength(min: 1, max: 32)();
  TextColumn get author => text().withLength(min: 1, max: 80)();
  TextColumn get description => text().nullable()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get payloadJson => text()();
  DateTimeColumn get installedAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(
  tables: [
    DailyEntries,
    ActivityLogs,
    Habits,
    HabitLogs,
    FoodItems,
    FoodLogs,
    Books,
    BookReadingLogs,
    MedicationItems,
    MedicationLogs,
    CaffeineLogs,
    InstalledModules,
  ],
)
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
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedStarterHabits();
          await _seedStarterFoods();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(activityLogs, activityLogs.estimatedCalories);
            await m.createTable(foodItems);
            await m.createTable(foodLogs);
            await _seedStarterFoods();
          }
          if (from < 3) {
            await m.createTable(books);
            await m.createTable(bookReadingLogs);
          }
          if (from < 4) {
            await m.createTable(medicationItems);
            await m.createTable(medicationLogs);
          }
          if (from < 5) {
            await m.addColumn(dailyEntries, dailyEntries.steps);
          }
          if (from < 6) {
            await m.addColumn(dailyEntries, dailyEntries.screenTimeMinutes);
          }
          if (from < 7) {
            await m.createTable(caffeineLogs);
            await m.addColumn(dailyEntries, dailyEntries.dayTagsCsv);
          }
          if (from < 8) {
            await m.addColumn(dailyEntries, dailyEntries.pulseBpm);
          }
          if (from < 9) {
            await m.createTable(installedModules);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
          await _ensurePerformanceIndexes();
        },
      );

  /// Canonical list of secondary foreign-key indexes maintained by Daylog.
  static const List<String> performanceIndexNames = [
    'idx_activity_logs_entry_id',
    'idx_food_logs_entry_id',
    'idx_habit_logs_entry_id',
    'idx_habit_logs_habit_id',
    'idx_book_reading_logs_entry_id',
    'idx_book_reading_logs_book_id',
    'idx_medication_logs_entry_id',
    'idx_medication_logs_medication_id',
    'idx_caffeine_logs_entry_id',
  ];

  /// Idempotently creates indexes on all foreign-key lookup columns so
  /// multi-year journal queries, joins, and cascade deletes stay fast on both
  /// freshly created and migrated databases without requiring a schema bump.
  Future<void> _ensurePerformanceIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_activity_logs_entry_id ON activity_logs (entry_id);',
      'CREATE INDEX IF NOT EXISTS idx_food_logs_entry_id ON food_logs (entry_id);',
      'CREATE INDEX IF NOT EXISTS idx_habit_logs_entry_id ON habit_logs (entry_id);',
      'CREATE INDEX IF NOT EXISTS idx_habit_logs_habit_id ON habit_logs (habit_id);',
      'CREATE INDEX IF NOT EXISTS idx_book_reading_logs_entry_id ON book_reading_logs (entry_id);',
      'CREATE INDEX IF NOT EXISTS idx_book_reading_logs_book_id ON book_reading_logs (book_id);',
      'CREATE INDEX IF NOT EXISTS idx_medication_logs_entry_id ON medication_logs (entry_id);',
      'CREATE INDEX IF NOT EXISTS idx_medication_logs_medication_id ON medication_logs (medication_id);',
      'CREATE INDEX IF NOT EXISTS idx_caffeine_logs_entry_id ON caffeine_logs (entry_id);',
    ];
    for (final sql in statements) {
      await customStatement(sql);
    }
  }

  /// Runs SQLite `PRAGMA quick_check` to verify structural B-tree and index
  /// integrity. Returns `true` only when SQLite reports a single `'ok'` row.
  Future<bool> checkIntegrity() async {
    try {
      final rows = await customSelect('PRAGMA quick_check;').get();
      if (rows.length != 1) return false;
      final value = rows.first.data.values.first?.toString().toLowerCase();
      return value == 'ok';
    } catch (_) {
      return false;
    }
  }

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

  Future<void> _seedStarterFoods() async {
    final existing = await select(foodItems).get();
    if (existing.isNotEmpty) return;

    // Rough everyday reference values (kcal per serving) — never exact.
    const starterFoods = [
      ('Dark chocolate', 'sweet', '1 bar (40 g)', 220),
      ('Milk chocolate', 'sweet', '1 bar (40 g)', 215),
      ('Chocolate square', 'sweet', '2 squares (15 g)', 80),
      ('Apple', 'fruit', '1 medium', 95),
      ('Banana', 'fruit', '1 medium', 105),
      ('Orange', 'fruit', '1 medium', 65),
      ('Mixed berries', 'fruit', '1 bowl (150 g)', 80),
      ('Oatmeal', 'meal', '1 bowl (250 g)', 240),
      ('Scrambled eggs', 'meal', '2 eggs', 180),
      ('Bread slice', 'meal', '1 slice (40 g)', 105),
      ('Sandwich', 'meal', '1 medium', 350),
      ('Chicken & rice', 'meal', '1 plate', 520),
      ('Pasta dish', 'meal', '1 plate', 480),
      ('Salad bowl', 'meal', '1 bowl', 210),
      ('Pizza slice', 'meal', '1 slice', 285),
      ('Plain yogurt', 'snack', '1 cup (150 g)', 100),
      ('Mixed nuts', 'snack', '1 handful (30 g)', 180),
      ('Granola bar', 'snack', '1 bar (35 g)', 150),
      ('Potato chips', 'snack', '1 small bag (35 g)', 190),
      ('Cookie', 'sweet', '1 medium', 110),
      ('Ice cream scoop', 'sweet', '1 scoop', 140),
      ('Coffee with milk', 'drink', '1 cup', 60),
      ('Orange juice', 'drink', '1 glass (250 ml)', 110),
      ('Smoothie', 'drink', '1 glass (300 ml)', 190),
    ];

    await batch((b) {
      b.insertAll(
        foodItems,
        [
          for (final item in starterFoods)
            FoodItemsCompanion.insert(
              name: item.$1,
              category: Value(item.$2),
              servingLabel: Value(item.$3),
              caloriesPerServing: item.$4,
              isCustom: const Value(false),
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
