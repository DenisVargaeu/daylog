import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart' hide MedicationItem;
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/activity_type.dart';
import '../../../shared/models/book_item.dart';
import '../../../shared/models/caffeine_and_tags.dart';
import '../../../shared/models/daily_record.dart';
import '../../../shared/models/food_item.dart';
import '../../../shared/models/medication_item.dart';
import '../../../shared/models/mood_level.dart';
import '../../../shared/models/sleep_quality.dart';
import '../../journal/data/journal_repository.dart';
import '../../modules/domain/daylog_module.dart';

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

@immutable
class ParsedDaylogImport {
  const ParsedDaylogImport({
    required this.schemaVersion,
    required this.exportedAt,
    required this.habits,
    this.foodItems = const [],
    this.books = const [],
    this.medications = const [],
    this.installedModules = const [],
    required this.records,
    required this.habitKeyByRecordDate,
    this.readingByRecordDate = const {},
    this.medicationsByRecordDate = const {},
  });

  final int schemaVersion;
  final DateTime? exportedAt;
  final List<({String name, String iconKey, bool isArchived})> habits;
  final List<
      ({
        String name,
        FoodCategory category,
        String servingLabel,
        int caloriesPerServing,
        bool isCustom,
        bool isArchived,
      })> foodItems;
  final List<({String title, int totalPages, bool isArchived})> books;
  final List<
      ({
        String name,
        String? dosage,
        List<String> scheduleTimes,
        Set<int> daysOfWeek,
        bool reminderEnabled,
        int reminderMinutesBefore,
        bool isTemporary,
        String? startDateKey,
        String? endDateKey,
        String? notes,
        bool isArchived,
      })> medications;
  final List<({DaylogModulePackage package, bool isEnabled})> installedModules;
  final List<DailyRecord> records;

  /// Maps `dateKey` -> completed habit names (matched case-insensitively on import).
  final Map<String, Set<String>> habitKeyByRecordDate;

  /// Maps `dateKey` -> list of `(bookTitle, totalPages, pageNumber)` reading logs.
  final Map<String, List<({String bookTitle, int totalPages, int pageNumber})>>
      readingByRecordDate;

  /// Maps `dateKey` -> list of `(medicationName, scheduledTime, takenAt)` dose logs.
  final Map<
      String,
      List<
          ({
            String medicationName,
            String scheduledTime,
            DateTime takenAt,
          })>> medicationsByRecordDate;
}

@immutable
class DatabaseStats {
  const DatabaseStats({
    required this.entryCount,
    required this.habitCount,
    required this.sizeBytes,
  });

  final int entryCount;
  final int habitCount;
  final int sizeBytes;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

/// Handles JSON export/import and raw SQLite backup/restore for Daylog.
class BackupService {
  BackupService(this._db, this._repository);

  final AppDatabase _db;
  final JournalRepository _repository;

  static const int currentExportVersion = 9;
  static const List<int> _sqliteMagicHeader = [
    0x53,
    0x51,
    0x4C,
    0x69,
    0x74,
    0x65,
    0x20,
    0x66,
    0x6F,
    0x72,
    0x6D,
    0x61,
    0x74,
    0x20,
    0x33,
    0x00,
  ];

  /// Serializes all habits, food catalog items, daily entries, activities,
  /// food logs, and habit completions into a clean, versioned JSON document.
  Future<String> buildJsonExport() async {
    final habits = await _repository.getAllHabits(includeArchived: true);
    final foodItems = await _repository.getAllFoodItems(includeArchived: true);
    final books = await _repository.getAllBooks(includeArchived: true);
    final medications =
        await _repository.getAllMedications(includeArchived: true);
    final rawModules = await _db.select(_db.installedModules).get();
    final exportedModules = <Map<String, dynamic>>[];
    for (final row in rawModules) {
      try {
        final pkg = DaylogModuleParser.parseJsonString(row.payloadJson);
        exportedModules.add({
          'isEnabled': row.isEnabled,
          'package': pkg.toJson(),
        });
      } catch (_) {}
    }
    final records = await _repository.getAllRecords();
    final habitNameById = {for (final h in habits) h.id: h.name};

    final payload = {
      'app': 'daylog',
      'schemaVersion': currentExportVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'habits': [
        for (final h in habits)
          {
            'name': h.name,
            'iconKey': h.iconKey,
            'isArchived': h.isArchived,
          },
      ],
      'foodItems': [
        for (final f in foodItems)
          {
            'name': f.name,
            'category': f.category.key,
            'servingLabel': f.servingLabel,
            'caloriesPerServing': f.caloriesPerServing,
            'isCustom': f.isCustom,
            'isArchived': f.isArchived,
          },
      ],
      'books': [
        for (final b in books)
          {
            'title': b.title,
            'totalPages': b.totalPages,
            'isArchived': b.isArchived,
          },
      ],
      'medications': [
        for (final m in medications)
          {
            'name': m.name,
            if (m.dosage != null) 'dosage': m.dosage,
            'scheduleTimes': m.scheduleTimes,
            'daysOfWeek': m.daysOfWeek.toList()..sort(),
            'reminderEnabled': m.reminderEnabled,
            'reminderMinutesBefore': m.reminderMinutesBefore,
            'isTemporary': m.isTemporary,
            if (m.startDateKey != null) 'startDateKey': m.startDateKey,
            if (m.endDateKey != null) 'endDateKey': m.endDateKey,
            if (m.notes != null) 'notes': m.notes,
            'isArchived': m.isArchived,
          },
      ],
      if (exportedModules.isNotEmpty) 'installedModules': exportedModules,
      'entries': [
        for (final r in records)
          {
            'dateKey': r.dateKey,
            if (r.weightKg != null) 'weightKg': r.weightKg,
            if (r.heightCm != null) 'heightCm': r.heightCm,
            if (r.sleepMinutes != null) 'sleepMinutes': r.sleepMinutes,
            if (r.sleepQuality != null) 'sleepQuality': r.sleepQuality!.score,
            if (r.hydrationMl != null) 'hydrationMl': r.hydrationMl,
            if (r.steps != null) 'steps': r.steps,
            if (r.screenTimeMinutes != null)
              'screenTimeMinutes': r.screenTimeMinutes,
            if (r.pulseBpm != null) 'pulseBpm': r.pulseBpm,
            if (r.mood != null) 'moodScore': r.mood!.score,
            if (r.notes != null) 'notes': r.notes,
            'activities': [
              for (final a in r.activities)
                {
                  'type': a.type.key,
                  'durationMinutes': a.durationMinutes,
                  if (a.intensity != null) 'intensity': a.intensity!.level,
                  if (a.estimatedCalories != null)
                    'estimatedCalories': a.estimatedCalories,
                  if (a.note != null) 'note': a.note,
                },
            ],
            'foodLogs': [
              for (final f in r.foodLogs)
                {
                  'foodName': f.foodName,
                  'servingLabel': f.servingLabel,
                  'servings': f.servings,
                  'caloriesPerServing': f.caloriesPerServing,
                  'totalCalories': f.totalCalories,
                  if (f.note != null) 'note': f.note,
                },
            ],
            'completedHabits': [
              for (final id in r.completedHabitIds)
                if (habitNameById.containsKey(id)) habitNameById[id],
            ],
            'readingLogs': [
              for (final rl in r.readingLogs)
                {
                  'bookTitle': rl.bookTitle,
                  'totalPages': rl.totalPages,
                  'pageNumber': rl.pageNumber,
                },
            ],
            'medicationLogs': [
              for (final ml in r.medicationLogs)
                {
                  'medicationName': ml.medicationName,
                  'scheduledTime': ml.scheduledTime,
                  'takenAt': ml.takenAt.toUtc().toIso8601String(),
                },
            ],
            'caffeineLogs': [
              for (final cl in r.caffeineLogs)
                {
                  'drinkType': cl.drinkType.key,
                  'caffeineMg': cl.caffeineMg,
                  'timeOfDay': cl.timeOfDay,
                  if (cl.note != null) 'note': cl.note,
                },
            ],
            if (r.dayTags.isNotEmpty) 'dayTags': r.dayTags,
          },
      ],
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Parses and validates a Daylog JSON export string without mutating the DB.
  ParsedDaylogImport parseJsonExport(String rawJson) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const BackupFormatException(
        'Selected file is not valid JSON.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupFormatException('Invalid Daylog backup structure.');
    }

    if (decoded['app'] != 'daylog') {
      throw const BackupFormatException(
        'This JSON file does not appear to be a Daylog export.',
      );
    }

    final version = decoded['schemaVersion'];
    if (version is! int || version < 1 || version > currentExportVersion) {
      throw BackupFormatException(
        'Unsupported Daylog export version: $version.',
      );
    }

    final exportedAtRaw = decoded['exportedAt'];
    final exportedAt =
        exportedAtRaw is String ? DateTime.tryParse(exportedAtRaw) : null;

    final habitsRaw = decoded['habits'];
    final parsedHabits = <({String name, String iconKey, bool isArchived})>[];
    if (habitsRaw is List) {
      for (final item in habitsRaw) {
        if (item is! Map<String, dynamic>) continue;
        final name = (item['name'] as String?)?.trim() ?? '';
        if (name.isEmpty || name.length > DaylogValidators.maxHabitNameLength) {
          continue;
        }
        final iconKey = (item['iconKey'] as String?) ?? 'check';
        final isArchived = item['isArchived'] == true;
        parsedHabits.add((
          name: name,
          iconKey: HabitDefinition.availableIcons.containsKey(iconKey)
              ? iconKey
              : 'check',
          isArchived: isArchived,
        ));
      }
    }

    final foodItemsRaw = decoded['foodItems'];
    final parsedFoodItems = <({
      String name,
      FoodCategory category,
      String servingLabel,
      int caloriesPerServing,
      bool isCustom,
      bool isArchived,
    })>[];
    if (foodItemsRaw is List) {
      for (final item in foodItemsRaw) {
        if (item is! Map<String, dynamic>) continue;
        final name = (item['name'] as String?)?.trim() ?? '';
        final servingLabel =
            (item['servingLabel'] as String?)?.trim() ?? '1 serving';
        final kcal = (item['caloriesPerServing'] as num?)?.round();
        if (name.isEmpty ||
            name.length > DaylogValidators.maxFoodNameLength ||
            servingLabel.isEmpty ||
            servingLabel.length > DaylogValidators.maxServingLabelLength ||
            kcal == null ||
            !DaylogValidators.isValidCaloriesPerServing(kcal)) {
          continue;
        }
        parsedFoodItems.add((
          name: name,
          category: FoodCategory.fromKey(
            (item['category'] as String?) ?? 'snack',
          ),
          servingLabel: servingLabel,
          caloriesPerServing: kcal,
          isCustom: item['isCustom'] != false,
          isArchived: item['isArchived'] == true,
        ));
      }
    }

    final booksRaw = decoded['books'];
    final parsedBooks = <({String title, int totalPages, bool isArchived})>[];
    if (booksRaw is List) {
      for (final item in booksRaw) {
        if (item is! Map<String, dynamic>) continue;
        final title = (item['title'] as String?)?.trim() ?? '';
        final totalPages = (item['totalPages'] as num?)?.round();
        if (title.isEmpty ||
            title.length > DaylogValidators.maxBookTitleLength ||
            totalPages == null ||
            !DaylogValidators.isValidBookTotalPages(totalPages)) {
          continue;
        }
        parsedBooks.add((
          title: title,
          totalPages: totalPages,
          isArchived: item['isArchived'] == true,
        ));
      }
    }

    final medicationsRaw = decoded['medications'];
    final parsedMedications = <({
      String name,
      String? dosage,
      List<String> scheduleTimes,
      Set<int> daysOfWeek,
      bool reminderEnabled,
      int reminderMinutesBefore,
      bool isTemporary,
      String? startDateKey,
      String? endDateKey,
      String? notes,
      bool isArchived,
    })>[];
    if (medicationsRaw is List) {
      for (final item in medicationsRaw) {
        if (item is! Map<String, dynamic>) continue;
        final name = (item['name'] as String?)?.trim() ?? '';
        if (name.isEmpty || name.length > 80) continue;
        final rawTimes = item['scheduleTimes'];
        final times = <String>[];
        if (rawTimes is List) {
          for (final t in rawTimes) {
            if (t is String && MedicationItem.parseTime(t) != null) {
              times.add(t.trim());
            }
          }
        }
        final rawDays = item['daysOfWeek'];
        final days = <int>{};
        if (rawDays is List) {
          for (final d in rawDays) {
            final n = (d as num?)?.round();
            if (n != null && n >= 1 && n <= 7) days.add(n);
          }
        }
        final lead = ((item['reminderMinutesBefore'] as num?)?.round() ?? 20)
            .clamp(0, 180);
        final startKey = (item['startDateKey'] as String?)?.trim();
        final endKey = (item['endDateKey'] as String?)?.trim();
        parsedMedications.add((
          name: name,
          dosage: (item['dosage'] as String?)?.trim(),
          scheduleTimes: times.isEmpty ? const ['08:00'] : times,
          daysOfWeek: days.isEmpty ? MedicationItem.allWeekdays : days,
          reminderEnabled: item['reminderEnabled'] != false,
          reminderMinutesBefore: lead,
          isTemporary: item['isTemporary'] == true,
          startDateKey: (startKey != null &&
                  DaylogDateUtils.tryParseDateKey(startKey) != null)
              ? startKey
              : null,
          endDateKey: (endKey != null &&
                  DaylogDateUtils.tryParseDateKey(endKey) != null)
              ? endKey
              : null,
          notes: (item['notes'] as String?)?.trim(),
          isArchived: item['isArchived'] == true,
        ));
      }
    }

    final entriesRaw = decoded['entries'];
    if (entriesRaw is! List) {
      throw const BackupFormatException('Export is missing an entries list.');
    }

    final parsedRecords = <DailyRecord>[];
    final habitNamesByDate = <String, Set<String>>{};
    final readingByDate =
        <String, List<({String bookTitle, int totalPages, int pageNumber})>>{};
    final medsByDate = <String,
        List<
            ({
              String medicationName,
              String scheduledTime,
              DateTime takenAt
            })>>{};
    final now = DateTime.now();

    for (final item in entriesRaw) {
      if (item is! Map<String, dynamic>) continue;
      final dateKey = item['dateKey'];
      if (dateKey is! String ||
          DaylogDateUtils.tryParseDateKey(dateKey) == null) {
        throw BackupFormatException('Invalid entry date in export: $dateKey');
      }

      final weightKg = (item['weightKg'] as num?)?.toDouble();
      final heightCm = (item['heightCm'] as num?)?.toDouble();
      final sleepMinutes = (item['sleepMinutes'] as num?)?.round();
      final sleepQualityScore = (item['sleepQuality'] as num?)?.round();
      final hydrationMl = (item['hydrationMl'] as num?)?.round();
      final steps = (item['steps'] as num?)?.round();
      final screenTimeMinutes = (item['screenTimeMinutes'] as num?)?.round();
      final pulseBpm = (item['pulseBpm'] as num?)?.round();
      final moodScore = (item['moodScore'] as num?)?.round();
      final notes = item['notes'] as String?;

      if (!DaylogValidators.isValidWeightKg(weightKg) ||
          !DaylogValidators.isValidHeightCm(heightCm) ||
          !DaylogValidators.isValidSleepMinutes(sleepMinutes) ||
          !DaylogValidators.isValidScore(sleepQualityScore) ||
          !DaylogValidators.isValidHydrationMl(hydrationMl) ||
          !DaylogValidators.isValidSteps(steps) ||
          !DaylogValidators.isValidScreenTimeMinutes(screenTimeMinutes) ||
          !DaylogValidators.isValidPulseBpm(pulseBpm) ||
          !DaylogValidators.isValidScore(moodScore)) {
        throw BackupFormatException(
          'Entry for $dateKey contains out-of-range values.',
        );
      }

      final activities = <ActivityItem>[];
      final rawActivities = item['activities'];
      if (rawActivities is List) {
        for (final rawAct in rawActivities) {
          if (rawAct is! Map<String, dynamic>) continue;
          final typeKey = (rawAct['type'] as String?) ?? 'other';
          final duration = (rawAct['durationMinutes'] as num?)?.round();
          if (duration == null ||
              duration < DaylogValidators.minActivityMinutes ||
              duration > DaylogValidators.maxActivityMinutes) {
            continue;
          }
          final rawCal = (rawAct['estimatedCalories'] as num?)?.round();
          activities.add(
            ActivityItem(
              type: ActivityType.fromKey(typeKey),
              durationMinutes: duration,
              intensity: ActivityIntensity.fromLevel(
                (rawAct['intensity'] as num?)?.round(),
              ),
              estimatedCalories:
                  DaylogValidators.isValidActivityCalories(rawCal)
                      ? rawCal
                      : null,
              note: rawAct['note'] as String?,
            ),
          );
        }
      }

      final foodLogs = <FoodLogItem>[];
      final rawFoodLogs = item['foodLogs'];
      if (rawFoodLogs is List) {
        for (final rawFood in rawFoodLogs) {
          if (rawFood is! Map<String, dynamic>) continue;
          final foodName = (rawFood['foodName'] as String?)?.trim() ?? '';
          final servingLabel =
              (rawFood['servingLabel'] as String?)?.trim() ?? '1 serving';
          final servings = (rawFood['servings'] as num?)?.toDouble() ?? 1.0;
          final kcalPerServing =
              (rawFood['caloriesPerServing'] as num?)?.round();
          if (foodName.isEmpty ||
              foodName.length > DaylogValidators.maxFoodNameLength ||
              servingLabel.isEmpty ||
              servingLabel.length > DaylogValidators.maxServingLabelLength ||
              !DaylogValidators.isValidServings(servings) ||
              kcalPerServing == null ||
              !DaylogValidators.isValidCaloriesPerServing(kcalPerServing)) {
            continue;
          }
          final totalKcal = (rawFood['totalCalories'] as num?)?.round() ??
              (servings * kcalPerServing).round();
          if (totalKcal < 0 || totalKcal > 50000) continue;
          foodLogs.add(
            FoodLogItem(
              foodName: foodName,
              servingLabel: servingLabel,
              servings: servings,
              caloriesPerServing: kcalPerServing,
              totalCalories: totalKcal,
              note: rawFood['note'] as String?,
            ),
          );
        }
      }

      final completedHabitNames = <String>{};
      final rawCompleted = item['completedHabits'];
      if (rawCompleted is List) {
        for (final h in rawCompleted) {
          if (h is String && h.trim().isNotEmpty) {
            completedHabitNames.add(h.trim());
          }
        }
      }
      habitNamesByDate[dateKey] = completedHabitNames;

      final readingLogsForDate =
          <({String bookTitle, int totalPages, int pageNumber})>[];
      final rawReadingLogs = item['readingLogs'];
      if (rawReadingLogs is List) {
        for (final rawReading in rawReadingLogs) {
          if (rawReading is! Map<String, dynamic>) continue;
          final bookTitle = (rawReading['bookTitle'] as String?)?.trim() ?? '';
          final totalPages = (rawReading['totalPages'] as num?)?.round();
          final pageNumber = (rawReading['pageNumber'] as num?)?.round();
          if (bookTitle.isEmpty ||
              bookTitle.length > DaylogValidators.maxBookTitleLength ||
              totalPages == null ||
              !DaylogValidators.isValidBookTotalPages(totalPages) ||
              pageNumber == null ||
              !DaylogValidators.isValidBookPageNumber(pageNumber, totalPages)) {
            continue;
          }
          readingLogsForDate.add((
            bookTitle: bookTitle,
            totalPages: totalPages,
            pageNumber: pageNumber,
          ));
        }
      }
      if (readingLogsForDate.isNotEmpty) {
        readingByDate[dateKey] = readingLogsForDate;
      }

      final medLogsForDate =
          <({String medicationName, String scheduledTime, DateTime takenAt})>[];
      final rawMedLogs = item['medicationLogs'];
      if (rawMedLogs is List) {
        for (final rawMed in rawMedLogs) {
          if (rawMed is! Map<String, dynamic>) continue;
          final medName = (rawMed['medicationName'] as String?)?.trim() ?? '';
          final slot = (rawMed['scheduledTime'] as String?)?.trim() ?? '';
          if (medName.isEmpty ||
              medName.length > 80 ||
              MedicationItem.parseTime(slot) == null) {
            continue;
          }
          final takenRaw = rawMed['takenAt'] as String?;
          final takenAt =
              (takenRaw != null ? DateTime.tryParse(takenRaw) : null) ?? now;
          medLogsForDate.add((
            medicationName: medName,
            scheduledTime: slot,
            takenAt: takenAt,
          ));
        }
      }
      if (medLogsForDate.isNotEmpty) {
        medsByDate[dateKey] = medLogsForDate;
      }

      final caffeineLogs = <CaffeineLogItem>[];
      final rawCaffeineLogs = item['caffeineLogs'];
      if (rawCaffeineLogs is List) {
        for (final rawCaff in rawCaffeineLogs) {
          if (rawCaff is! Map<String, dynamic>) continue;
          final mg = (rawCaff['caffeineMg'] as num?)?.round();
          final timeStr = (rawCaff['timeOfDay'] as String?)?.trim() ?? '';
          if (mg == null ||
              !DaylogValidators.isValidCaffeineMg(mg) ||
              !DaylogValidators.isValidTimeOfDay(timeStr)) {
            continue;
          }
          caffeineLogs.add(
            CaffeineLogItem(
              drinkType: CaffeineDrinkType.fromKey(
                rawCaff['drinkType'] as String?,
              ),
              caffeineMg: mg,
              timeOfDay: timeStr,
              note: rawCaff['note'] as String?,
            ),
          );
        }
        caffeineLogs.sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
      }

      final dayTagsRaw = item['dayTags'];
      final parsedTags = dayTagsRaw is List
          ? DayTagCodec.normalizeList(
              dayTagsRaw.whereType<String>(),
            )
          : const <String>[];

      parsedRecords.add(
        DailyRecord(
          dateKey: dateKey,
          weightKg: weightKg,
          heightCm: heightCm,
          sleepMinutes: sleepMinutes,
          sleepQuality: SleepQuality.fromScore(sleepQualityScore),
          hydrationMl: hydrationMl,
          steps: steps,
          screenTimeMinutes: screenTimeMinutes,
          pulseBpm: pulseBpm,
          mood: MoodLevel.fromScore(moodScore),
          notes: notes,
          activities: activities,
          foodLogs: foodLogs,
          caffeineLogs: caffeineLogs,
          dayTags: parsedTags,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    final parsedModules = <({DaylogModulePackage package, bool isEnabled})>[];
    final modulesRaw = decoded['installedModules'];
    if (modulesRaw is List) {
      for (final item in modulesRaw) {
        if (item is! Map<String, dynamic>) continue;
        final pkgRaw = item['package'];
        if (pkgRaw is! Map<String, dynamic>) continue;
        try {
          final pkg = DaylogModuleParser.parseJsonMap(pkgRaw);
          parsedModules.add((
            package: pkg,
            isEnabled: item['isEnabled'] != false,
          ));
        } catch (_) {}
      }
    }

    return ParsedDaylogImport(
      schemaVersion: version,
      exportedAt: exportedAt,
      habits: parsedHabits,
      foodItems: parsedFoodItems,
      books: parsedBooks,
      medications: parsedMedications,
      installedModules: parsedModules,
      records: parsedRecords,
      habitKeyByRecordDate: habitNamesByDate,
      readingByRecordDate: readingByDate,
      medicationsByRecordDate: medsByDate,
    );
  }

  /// Imports a validated [ParsedDaylogImport] atomically in a single transaction.
  Future<void> applyJsonImport(
    ParsedDaylogImport parsed, {
    required bool replaceExisting,
  }) async {
    await _db.transaction(() async {
      if (replaceExisting) {
        await _db.delete(_db.caffeineLogs).go();
        await _db.delete(_db.medicationLogs).go();
        await _db.delete(_db.bookReadingLogs).go();
        await _db.delete(_db.habitLogs).go();
        await _db.delete(_db.foodLogs).go();
        await _db.delete(_db.activityLogs).go();
        await _db.delete(_db.dailyEntries).go();
        await _db.delete(_db.habits).go();
        await _db.delete(_db.books).go();
        await _db.delete(_db.medicationItems).go();
        if (parsed.foodItems.isNotEmpty) {
          await _db.delete(_db.foodItems).go();
        }
        await _db.delete(_db.installedModules).go();
      }

      if (parsed.installedModules.isNotEmpty) {
        final now = DateTime.now();
        for (final mod in parsed.installedModules) {
          final existing = await (_db.select(_db.installedModules)
                ..where((t) => t.moduleId.equals(mod.package.id)))
              .getSingleOrNull();
          if (existing == null) {
            await _db.into(_db.installedModules).insert(
                  InstalledModulesCompanion.insert(
                    moduleId: mod.package.id,
                    name: mod.package.name.en,
                    version: mod.package.version,
                    author: mod.package.author,
                    description: Value(mod.package.description?.en),
                    isEnabled: Value(mod.isEnabled),
                    payloadJson: mod.package.toPrettyJson(),
                    installedAt: Value(now),
                    updatedAt: Value(now),
                  ),
                );
          }
        }
      }

      // Import food catalog items, deduplicating by lowercase name.
      if (parsed.foodItems.isNotEmpty) {
        final existingFoods = await _db.select(_db.foodItems).get();
        final existingFoodNames = {
          for (final f in existingFoods) f.name.toLowerCase(),
        };
        for (final f in parsed.foodItems) {
          final key = f.name.toLowerCase();
          if (!existingFoodNames.contains(key)) {
            await _db.into(_db.foodItems).insert(
                  FoodItemsCompanion.insert(
                    name: f.name,
                    category: Value(f.category.key),
                    servingLabel: Value(f.servingLabel),
                    caloriesPerServing: f.caloriesPerServing,
                    isCustom: Value(f.isCustom),
                    isArchived: Value(f.isArchived),
                  ),
                );
            existingFoodNames.add(key);
          }
        }
      }

      // Build name -> habitId map, inserting missing habits cleanly.
      final currentHabits = await _db.select(_db.habits).get();
      final habitIdByLowerName = <String, int>{
        for (final h in currentHabits) h.name.toLowerCase(): h.id,
      };
      var nextOrder = currentHabits.isEmpty
          ? 0
          : currentHabits
                  .map((h) => h.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;

      for (final h in parsed.habits) {
        final key = h.name.toLowerCase();
        if (!habitIdByLowerName.containsKey(key)) {
          final id = await _db.into(_db.habits).insert(
                HabitsCompanion.insert(
                  name: h.name,
                  iconKey: Value(h.iconKey),
                  sortOrder: Value(nextOrder++),
                  isArchived: Value(h.isArchived),
                ),
              );
          habitIdByLowerName[key] = id;
        }
      }

      // Build lowercase title -> book record map, inserting missing books cleanly.
      final currentBooks = await _db.select(_db.books).get();
      final bookByLowerTitle =
          <String, ({int id, String title, int totalPages})>{
        for (final b in currentBooks)
          b.title.toLowerCase(): (
            id: b.id,
            title: b.title,
            totalPages: b.totalPages,
          ),
      };
      for (final b in parsed.books) {
        final key = b.title.toLowerCase();
        if (!bookByLowerTitle.containsKey(key)) {
          final id = await _db.into(_db.books).insert(
                BooksCompanion.insert(
                  title: b.title,
                  totalPages: b.totalPages,
                  isArchived: Value(b.isArchived),
                ),
              );
          bookByLowerTitle[key] = (
            id: id,
            title: b.title,
            totalPages: b.totalPages,
          );
        }
      }

      // Build lowercase name -> medication map, inserting missing medications cleanly.
      final currentMeds = await _db.select(_db.medicationItems).get();
      final medByLowerName = <String, ({int id, String name, String? dosage})>{
        for (final m in currentMeds)
          m.name.toLowerCase(): (id: m.id, name: m.name, dosage: m.dosage),
      };
      for (final m in parsed.medications) {
        final key = m.name.toLowerCase();
        if (!medByLowerName.containsKey(key)) {
          final id = await _db.into(_db.medicationItems).insert(
                MedicationItemsCompanion.insert(
                  name: m.name,
                  dosage: Value(m.dosage),
                  scheduleTimesCsv: Value(
                    MedicationItem.timesToCsv(m.scheduleTimes),
                  ),
                  daysOfWeekCsv: Value(MedicationItem.daysToCsv(m.daysOfWeek)),
                  reminderEnabled: Value(m.reminderEnabled),
                  reminderMinutesBefore: Value(m.reminderMinutesBefore),
                  isTemporary: Value(m.isTemporary),
                  startDateKey: Value(m.startDateKey),
                  endDateKey: Value(m.endDateKey),
                  notes: Value(m.notes),
                  isArchived: Value(m.isArchived),
                ),
              );
          medByLowerName[key] = (id: id, name: m.name, dosage: m.dosage);
        }
      }

      for (final record in parsed.records) {
        final completedNames =
            parsed.habitKeyByRecordDate[record.dateKey] ?? const <String>{};
        final completedIds = <int>{};
        for (final name in completedNames) {
          final lower = name.toLowerCase();
          var id = habitIdByLowerName[lower];
          if (id == null) {
            id = await _db.into(_db.habits).insert(
                  HabitsCompanion.insert(
                    name: name,
                    sortOrder: Value(nextOrder++),
                  ),
                );
            habitIdByLowerName[lower] = id;
          }
          completedIds.add(id);
        }

        final rawReadings =
            parsed.readingByRecordDate[record.dateKey] ?? const [];
        final resolvedReadings = <BookReadingLogItem>[];
        for (final rl in rawReadings) {
          final lower = rl.bookTitle.toLowerCase();
          var book = bookByLowerTitle[lower];
          if (book == null) {
            final id = await _db.into(_db.books).insert(
                  BooksCompanion.insert(
                    title: rl.bookTitle,
                    totalPages: rl.totalPages,
                  ),
                );
            book = (
              id: id,
              title: rl.bookTitle,
              totalPages: rl.totalPages,
            );
            bookByLowerTitle[lower] = book;
          }
          resolvedReadings.add(
            BookReadingLogItem(
              bookId: book.id,
              bookTitle: book.title,
              totalPages: book.totalPages,
              pageNumber: rl.pageNumber.clamp(0, book.totalPages),
            ),
          );
        }

        final rawMedLogs =
            parsed.medicationsByRecordDate[record.dateKey] ?? const [];
        final resolvedMedLogs = <MedicationLogItem>[];
        for (final ml in rawMedLogs) {
          final lower = ml.medicationName.toLowerCase();
          var med = medByLowerName[lower];
          if (med == null) {
            final id = await _db.into(_db.medicationItems).insert(
                  MedicationItemsCompanion.insert(
                    name: ml.medicationName,
                    scheduleTimesCsv: Value(ml.scheduledTime),
                  ),
                );
            med = (id: id, name: ml.medicationName, dosage: null);
            medByLowerName[lower] = med;
          }
          resolvedMedLogs.add(
            MedicationLogItem(
              medicationId: med.id,
              medicationName: med.name,
              dosage: med.dosage,
              scheduledTime: ml.scheduledTime,
              takenAt: ml.takenAt,
            ),
          );
        }

        await _repository.saveRecord(
          record.copyWith(
            completedHabitIds: completedIds,
            readingLogs: resolvedReadings,
            medicationLogs: resolvedMedLogs,
          ),
        );
      }
    });
  }

  /// Writes a self-contained SQLite backup into a temporary file and returns it.
  Future<File> createTemporarySqliteBackup() async {
    final tempDir = await getTemporaryDirectory();
    final dateTag = DaylogDateUtils.toDateKey(DateTime.now());
    final backupPath = p.join(tempDir.path, 'daylog-backup-$dateTag.sqlite');
    await _db.createBackupFile(backupPath);
    return File(backupPath);
  }

  /// Validates that [candidateFile] is a real SQLite database containing Daylog tables.
  Future<void> validateSqliteBackupFile(File candidateFile) async {
    if (!await candidateFile.exists()) {
      throw const BackupFormatException('Selected backup file does not exist.');
    }
    final bytes = await candidateFile.openRead(0, 16).fold<List<int>>(
      <int>[],
      (acc, chunk) => acc..addAll(chunk),
    );
    if (bytes.length < 16) {
      throw const BackupFormatException(
          'File is too small to be a SQLite backup.');
    }
    for (var i = 0; i < 16; i++) {
      if (bytes[i] != _sqliteMagicHeader[i]) {
        throw const BackupFormatException(
          'Selected file is not a valid SQLite database.',
        );
      }
    }

    // Validate against a temporary copy so we never mutate the user's backup
    // file (and safely support read-only SAF paths).
    final tempDir = await getTemporaryDirectory();
    final validationCopy = File(
      p.join(
        tempDir.path,
        'daylog-validate-${DateTime.now().microsecondsSinceEpoch}.sqlite',
      ),
    );
    await candidateFile.copy(validationCopy.path);
    final tempDb = AppDatabase(NativeDatabase(validationCopy));
    try {
      final result = await tempDb
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('daily_entries', 'activity_logs', 'habits', 'habit_logs')",
          )
          .get();
      if (result.length < 4) {
        throw const BackupFormatException(
          'This SQLite file does not contain Daylog journal tables.',
        );
      }
    } on BackupFormatException {
      rethrow;
    } catch (_) {
      throw const BackupFormatException(
        'Could not open SQLite backup file. It may be corrupted.',
      );
    } finally {
      await tempDb.close();
      for (final suffix in ['', '-wal', '-shm']) {
        final f = File('${validationCopy.path}$suffix');
        if (await f.exists()) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }
    }
  }

  /// Atomically replaces the local SQLite database file with [verifiedBackup].
  /// Caller MUST increment `databaseEpochProvider` immediately afterward.
  Future<void> restoreSqliteBackup(File verifiedBackup) async {
    await validateSqliteBackupFile(verifiedBackup);
    final targetFile = await AppDatabase.getDatabaseFile();

    // Stage the backup beside the target BEFORE closing the active DB so an
    // I/O or disk-full error cannot leave the current database half-overwritten.
    final stagedFile = File('${targetFile.path}.restore_tmp');
    if (await stagedFile.exists()) {
      await stagedFile.delete();
    }
    await verifiedBackup.copy(stagedFile.path);

    // Close active DB cleanly before swapping the file on disk.
    await _db.close();

    // Remove WAL/SHM sidecar files if present so SQLite opens cleanly.
    final walFile = File('${targetFile.path}-wal');
    final shmFile = File('${targetFile.path}-shm');
    if (await walFile.exists()) await walFile.delete();
    if (await shmFile.exists()) await shmFile.delete();
    if (await targetFile.exists()) await targetFile.delete();

    await stagedFile.rename(targetFile.path);
  }

  /// Computes local database statistics for the About / Settings screen.
  Future<DatabaseStats> getDatabaseStats() async {
    final entries = await _db.select(_db.dailyEntries).get();
    final habits = await _db.select(_db.habits).get();
    var sizeBytes = 0;
    try {
      final dbFile = await AppDatabase.getDatabaseFile();
      if (await dbFile.exists()) {
        sizeBytes = await dbFile.length();
      }
    } catch (_) {
      // In-memory test databases won't have a path_provider file.
    }
    return DatabaseStats(
      entryCount: entries.length,
      habitCount: habits.length,
      sizeBytes: sizeBytes,
    );
  }
}
