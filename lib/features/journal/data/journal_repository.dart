import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart' hide MedicationItem;
import '../../../core/database/app_database.dart' as db show MedicationItem;
import '../../../core/database/database_provider.dart';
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

/// Exception thrown when a journal write fails domain validation.
class JournalValidationException implements Exception {
  const JournalValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Repository encapsulating all SQLite reads, reactive streams, and validated
/// transactional writes for daily entries, activities, and habits.
class JournalRepository {
  JournalRepository(this._db);

  final AppDatabase _db;

  /// Watches all daily entries ordered newest-first, hydrated with activities
  /// and completed habit IDs. Reacts to changes across any related table.
  ///
  /// Coalesces bursts of Drift table notifications within a single microtask
  /// and discards stale out-of-order reads via a monotonic generation counter
  /// so a slower query can never overwrite a newer write.
  Stream<List<DailyRecord>> watchAllRecords() {
    final controller = StreamController<List<DailyRecord>>.broadcast();
    final subscriptions = <StreamSubscription<dynamic>>[];
    var generation = 0;
    var emitScheduled = false;

    void scheduleEmit() {
      if (controller.isClosed || emitScheduled) return;
      emitScheduled = true;
      scheduleMicrotask(() async {
        emitScheduled = false;
        if (controller.isClosed) return;
        final myGen = ++generation;
        try {
          final records = await getAllRecords();
          if (!controller.isClosed && myGen == generation) {
            controller.add(records);
          }
        } catch (error, stackTrace) {
          if (!controller.isClosed && myGen == generation) {
            controller.addError(error, stackTrace);
          }
        }
      });
    }

    controller.onListen = () {
      subscriptions.add(
        _db.select(_db.dailyEntries).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.activityLogs).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.foodLogs).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.habitLogs).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.bookReadingLogs).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.books).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.medicationLogs).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.medicationItems).watch().listen((_) => scheduleEmit()),
      );
      subscriptions.add(
        _db.select(_db.caffeineLogs).watch().listen((_) => scheduleEmit()),
      );
      scheduleEmit();
    };

    controller.onCancel = () async {
      generation++;
      for (final sub in subscriptions) {
        await sub.cancel();
      }
      subscriptions.clear();
    };

    return controller.stream;
  }

  /// Watches a single day's record by canonical `YYYY-MM-DD` key.
  Stream<DailyRecord?> watchRecordByDateKey(String dateKey) {
    return watchAllRecords().map((records) {
      for (final r in records) {
        if (r.dateKey == dateKey) return r;
      }
      return null;
    });
  }

  /// Fetches all records hydrated with activities and completed habits.
  Future<List<DailyRecord>> getAllRecords() async {
    final entries = await (_db.select(_db.dailyEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.dateKey)]))
        .get();

    if (entries.isEmpty) return const [];

    final allActivities = await _db.select(_db.activityLogs).get();
    final allFoodLogs = await _db.select(_db.foodLogs).get();
    final allHabitLogs = await (_db.select(_db.habitLogs)
          ..where((t) => t.completed.equals(true)))
        .get();
    final allBooks = await _db.select(_db.books).get();
    final allReadingLogs = await _db.select(_db.bookReadingLogs).get();
    final allMedications = await _db.select(_db.medicationItems).get();
    final allMedicationLogs = await _db.select(_db.medicationLogs).get();
    final allCaffeineLogs = await _db.select(_db.caffeineLogs).get();

    final booksById = {for (final b in allBooks) b.id: b};
    final medsById = {for (final m in allMedications) m.id: m};

    final activitiesByEntry = <int, List<ActivityItem>>{};
    for (final row in allActivities) {
      activitiesByEntry.putIfAbsent(row.entryId, () => []).add(
            ActivityItem(
              id: row.id,
              type: ActivityType.fromKey(row.activityType),
              durationMinutes: row.durationMinutes,
              intensity: ActivityIntensity.fromLevel(row.intensity),
              estimatedCalories: row.estimatedCalories,
              note: row.note,
            ),
          );
    }

    final foodLogsByEntry = <int, List<FoodLogItem>>{};
    for (final row in allFoodLogs) {
      foodLogsByEntry.putIfAbsent(row.entryId, () => []).add(
            FoodLogItem(
              id: row.id,
              foodItemId: row.foodItemId,
              foodName: row.foodName,
              servingLabel: row.servingLabel,
              servings: row.servings,
              caloriesPerServing: row.caloriesPerServing,
              totalCalories: row.totalCalories,
              note: row.note,
            ),
          );
    }

    final habitsByEntry = <int, Set<int>>{};
    for (final row in allHabitLogs) {
      habitsByEntry.putIfAbsent(row.entryId, () => {}).add(row.habitId);
    }

    final readingLogsByEntry = <int, List<BookReadingLogItem>>{};
    for (final row in allReadingLogs) {
      final book = booksById[row.bookId];
      if (book == null) continue;
      readingLogsByEntry.putIfAbsent(row.entryId, () => []).add(
            BookReadingLogItem(
              id: row.id,
              bookId: row.bookId,
              bookTitle: book.title,
              totalPages: book.totalPages,
              pageNumber: row.pageNumber,
            ),
          );
    }

    final medicationLogsByEntry = <int, List<MedicationLogItem>>{};
    for (final row in allMedicationLogs) {
      final med = medsById[row.medicationId];
      if (med == null) continue;
      medicationLogsByEntry.putIfAbsent(row.entryId, () => []).add(
            MedicationLogItem(
              id: row.id,
              medicationId: row.medicationId,
              medicationName: med.name,
              dosage: med.dosage,
              scheduledTime: row.scheduledTime,
              takenAt: row.takenAt,
            ),
          );
    }

    final caffeineLogsByEntry = <int, List<CaffeineLogItem>>{};
    for (final row in allCaffeineLogs) {
      caffeineLogsByEntry.putIfAbsent(row.entryId, () => []).add(
            CaffeineLogItem(
              id: row.id,
              drinkType: CaffeineDrinkType.fromKey(row.drinkType),
              caffeineMg: row.caffeineMg,
              timeOfDay: row.timeOfDay,
              note: row.note,
            ),
          );
    }
    for (final list in caffeineLogsByEntry.values) {
      list.sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
    }

    return [
      for (final entry in entries)
        DailyRecord(
          id: entry.id,
          dateKey: entry.dateKey,
          weightKg: entry.weightKg,
          heightCm: entry.heightCm,
          sleepMinutes: entry.sleepMinutes,
          sleepQuality: SleepQuality.fromScore(entry.sleepQuality),
          hydrationMl: entry.hydrationMl,
          steps: entry.steps,
          screenTimeMinutes: entry.screenTimeMinutes,
          pulseBpm: entry.pulseBpm,
          mood: MoodLevel.fromScore(entry.moodScore),
          notes: entry.notes,
          activities:
              List.unmodifiable(activitiesByEntry[entry.id] ?? const []),
          foodLogs: List.unmodifiable(foodLogsByEntry[entry.id] ?? const []),
          completedHabitIds:
              Set.unmodifiable(habitsByEntry[entry.id] ?? const <int>{}),
          readingLogs:
              List.unmodifiable(readingLogsByEntry[entry.id] ?? const []),
          medicationLogs:
              List.unmodifiable(medicationLogsByEntry[entry.id] ?? const []),
          caffeineLogs:
              List.unmodifiable(caffeineLogsByEntry[entry.id] ?? const []),
          dayTags: DayTagCodec.parseCsv(entry.dayTagsCsv),
          createdAt: entry.createdAt,
          updatedAt: entry.updatedAt,
        ),
    ];
  }

  /// Fetches a single record by canonical date key (`YYYY-MM-DD`).
  Future<DailyRecord?> getRecordByDateKey(String dateKey) async {
    final entry = await (_db.select(_db.dailyEntries)
          ..where((t) => t.dateKey.equals(dateKey)))
        .getSingleOrNull();
    if (entry == null) return null;

    final activities = await (_db.select(_db.activityLogs)
          ..where((t) => t.entryId.equals(entry.id)))
        .get();

    final foodLogs = await (_db.select(_db.foodLogs)
          ..where((t) => t.entryId.equals(entry.id)))
        .get();

    final habitLogs = await (_db.select(_db.habitLogs)
          ..where(
            (t) => t.entryId.equals(entry.id) & t.completed.equals(true),
          ))
        .get();

    final readingLogsRows = await (_db.select(_db.bookReadingLogs)
          ..where((t) => t.entryId.equals(entry.id)))
        .get();
    final medicationLogRows = await (_db.select(_db.medicationLogs)
          ..where((t) => t.entryId.equals(entry.id)))
        .get();
    final caffeineLogRows = await (_db.select(_db.caffeineLogs)
          ..where((t) => t.entryId.equals(entry.id)))
        .get();
    final booksById = {
      for (final b in await _db.select(_db.books).get()) b.id: b,
    };
    final medsById = {
      for (final m in await _db.select(_db.medicationItems).get()) m.id: m,
    };
    final caffeineItems = [
      for (final row in caffeineLogRows)
        CaffeineLogItem(
          id: row.id,
          drinkType: CaffeineDrinkType.fromKey(row.drinkType),
          caffeineMg: row.caffeineMg,
          timeOfDay: row.timeOfDay,
          note: row.note,
        ),
    ]..sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));

    return DailyRecord(
      id: entry.id,
      dateKey: entry.dateKey,
      weightKg: entry.weightKg,
      heightCm: entry.heightCm,
      sleepMinutes: entry.sleepMinutes,
      sleepQuality: SleepQuality.fromScore(entry.sleepQuality),
      hydrationMl: entry.hydrationMl,
      steps: entry.steps,
      screenTimeMinutes: entry.screenTimeMinutes,
      pulseBpm: entry.pulseBpm,
      mood: MoodLevel.fromScore(entry.moodScore),
      notes: entry.notes,
      activities: [
        for (final row in activities)
          ActivityItem(
            id: row.id,
            type: ActivityType.fromKey(row.activityType),
            durationMinutes: row.durationMinutes,
            intensity: ActivityIntensity.fromLevel(row.intensity),
            estimatedCalories: row.estimatedCalories,
            note: row.note,
          ),
      ],
      foodLogs: [
        for (final row in foodLogs)
          FoodLogItem(
            id: row.id,
            foodItemId: row.foodItemId,
            foodName: row.foodName,
            servingLabel: row.servingLabel,
            servings: row.servings,
            caloriesPerServing: row.caloriesPerServing,
            totalCalories: row.totalCalories,
            note: row.note,
          ),
      ],
      completedHabitIds: {for (final h in habitLogs) h.habitId},
      readingLogs: [
        for (final row in readingLogsRows)
          if (booksById.containsKey(row.bookId))
            BookReadingLogItem(
              id: row.id,
              bookId: row.bookId,
              bookTitle: booksById[row.bookId]!.title,
              totalPages: booksById[row.bookId]!.totalPages,
              pageNumber: row.pageNumber,
            ),
      ],
      medicationLogs: [
        for (final row in medicationLogRows)
          if (medsById.containsKey(row.medicationId))
            MedicationLogItem(
              id: row.id,
              medicationId: row.medicationId,
              medicationName: medsById[row.medicationId]!.name,
              dosage: medsById[row.medicationId]!.dosage,
              scheduledTime: row.scheduledTime,
              takenAt: row.takenAt,
            ),
      ],
      caffeineLogs: List.unmodifiable(caffeineItems),
      dayTags: DayTagCodec.parseCsv(entry.dayTagsCsv),
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
    );
  }

  /// Returns the most recently recorded height in centimeters, if any.
  Future<({double heightCm, String dateKey})?> getLatestRecordedHeight() async {
    final row = await (_db.select(_db.dailyEntries)
          ..where((t) => t.heightCm.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.dateKey)])
          ..limit(1))
        .getSingleOrNull();
    if (row == null || row.heightCm == null) return null;
    return (heightCm: row.heightCm!, dateKey: row.dateKey);
  }

  /// Validates and atomically upserts a daily journal record with its activities
  /// and habit completions. Returns the saved entry ID.
  Future<int> saveRecord(DailyRecord record) async {
    _validateRecord(record);
    final now = DateTime.now();

    return _db.transaction(() async {
      final existing = await (_db.select(_db.dailyEntries)
            ..where((t) => t.dateKey.equals(record.dateKey)))
          .getSingleOrNull();

      final trimmedNotes =
          record.notes?.trim().isEmpty ?? true ? null : record.notes!.trim();
      final tagsCsv = DayTagCodec.toCsv(record.dayTags);

      int entryId;
      if (existing == null) {
        entryId = await _db.into(_db.dailyEntries).insert(
              DailyEntriesCompanion.insert(
                dateKey: record.dateKey,
                weightKg: Value(record.weightKg),
                heightCm: Value(record.heightCm),
                sleepMinutes: Value(record.sleepMinutes),
                sleepQuality: Value(record.sleepQuality?.score),
                hydrationMl: Value(record.hydrationMl),
                steps: Value(record.steps),
                screenTimeMinutes: Value(record.screenTimeMinutes),
                pulseBpm: Value(record.pulseBpm),
                moodScore: Value(record.mood?.score),
                notes: Value(trimmedNotes),
                dayTagsCsv: Value(tagsCsv),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        entryId = existing.id;
        await (_db.update(_db.dailyEntries)..where((t) => t.id.equals(entryId)))
            .write(
          DailyEntriesCompanion(
            weightKg: Value(record.weightKg),
            heightCm: Value(record.heightCm),
            sleepMinutes: Value(record.sleepMinutes),
            sleepQuality: Value(record.sleepQuality?.score),
            hydrationMl: Value(record.hydrationMl),
            steps: Value(record.steps),
            screenTimeMinutes: Value(record.screenTimeMinutes),
            pulseBpm: Value(record.pulseBpm),
            moodScore: Value(record.mood?.score),
            notes: Value(trimmedNotes),
            dayTagsCsv: Value(tagsCsv),
            updatedAt: Value(now),
          ),
        );
      }

      // Replace activities for this entry cleanly.
      await (_db.delete(_db.activityLogs)
            ..where((t) => t.entryId.equals(entryId)))
          .go();

      if (record.activities.isNotEmpty) {
        await _db.batch((b) {
          b.insertAll(
            _db.activityLogs,
            [
              for (final act in record.activities)
                ActivityLogsCompanion.insert(
                  entryId: entryId,
                  activityType: act.type.key,
                  durationMinutes: act.durationMinutes,
                  intensity: Value(act.intensity?.level),
                  estimatedCalories: Value(act.estimatedCalories),
                  note: Value(
                    act.note?.trim().isEmpty ?? true ? null : act.note!.trim(),
                  ),
                ),
            ],
          );
        });
      }

      // Replace food & snack logs for this entry cleanly.
      await (_db.delete(_db.foodLogs)..where((t) => t.entryId.equals(entryId)))
          .go();

      if (record.foodLogs.isNotEmpty) {
        final validFoodIds =
            (await _db.select(_db.foodItems).get()).map((f) => f.id).toSet();
        await _db.batch((b) {
          b.insertAll(
            _db.foodLogs,
            [
              for (final food in record.foodLogs)
                FoodLogsCompanion.insert(
                  entryId: entryId,
                  foodItemId: Value(
                    food.foodItemId != null &&
                            validFoodIds.contains(food.foodItemId)
                        ? food.foodItemId
                        : null,
                  ),
                  foodName: food.foodName.trim(),
                  servingLabel: food.servingLabel.trim(),
                  servings: Value(food.servings),
                  caloriesPerServing: food.caloriesPerServing,
                  totalCalories: food.totalCalories,
                  note: Value(
                    food.note?.trim().isEmpty ?? true
                        ? null
                        : food.note!.trim(),
                  ),
                ),
            ],
          );
        });
      }

      // Replace habit completions for this entry cleanly.
      await (_db.delete(_db.habitLogs)..where((t) => t.entryId.equals(entryId)))
          .go();

      if (record.completedHabitIds.isNotEmpty) {
        // Filter to existing habit IDs so foreign key constraints never fail.
        final validHabitIds =
            (await _db.select(_db.habits).get()).map((h) => h.id).toSet();
        final toInsert = record.completedHabitIds.intersection(validHabitIds);
        if (toInsert.isNotEmpty) {
          await _db.batch((b) {
            b.insertAll(
              _db.habitLogs,
              [
                for (final habitId in toInsert)
                  HabitLogsCompanion.insert(
                    entryId: entryId,
                    habitId: habitId,
                    completed: const Value(true),
                  ),
              ],
            );
          });
        }
      }

      // Replace book reading progress logs for this entry cleanly.
      await (_db.delete(_db.bookReadingLogs)
            ..where((t) => t.entryId.equals(entryId)))
          .go();

      if (record.readingLogs.isNotEmpty) {
        final booksById = {
          for (final b in await _db.select(_db.books).get()) b.id: b,
        };
        final dedupedByBook = <int, BookReadingLogItem>{};
        for (final log in record.readingLogs) {
          if (booksById.containsKey(log.bookId)) {
            dedupedByBook[log.bookId] = log;
          }
        }
        if (dedupedByBook.isNotEmpty) {
          await _db.batch((b) {
            b.insertAll(
              _db.bookReadingLogs,
              [
                for (final log in dedupedByBook.values)
                  BookReadingLogsCompanion.insert(
                    entryId: entryId,
                    bookId: log.bookId,
                    pageNumber: log.pageNumber.clamp(
                      0,
                      booksById[log.bookId]!.totalPages,
                    ),
                    updatedAt: Value(now),
                  ),
              ],
            );
          });
        }
      }

      // Replace medication dose check-offs for this entry cleanly.
      await (_db.delete(_db.medicationLogs)
            ..where((t) => t.entryId.equals(entryId)))
          .go();

      if (record.medicationLogs.isNotEmpty) {
        final validMedIds = (await _db.select(_db.medicationItems).get())
            .map((m) => m.id)
            .toSet();
        final deduped = <String, MedicationLogItem>{};
        for (final log in record.medicationLogs) {
          if (validMedIds.contains(log.medicationId) &&
              MedicationItem.parseTime(log.scheduledTime) != null) {
            deduped[log.slotKey] = log;
          }
        }
        if (deduped.isNotEmpty) {
          await _db.batch((b) {
            b.insertAll(
              _db.medicationLogs,
              [
                for (final log in deduped.values)
                  MedicationLogsCompanion.insert(
                    entryId: entryId,
                    medicationId: log.medicationId,
                    scheduledTime: log.scheduledTime,
                    takenAt: Value(log.takenAt),
                  ),
              ],
            );
          });
        }
      }

      // Replace caffeine logs for this entry cleanly.
      await (_db.delete(_db.caffeineLogs)
            ..where((t) => t.entryId.equals(entryId)))
          .go();

      if (record.caffeineLogs.isNotEmpty) {
        await _db.batch((b) {
          b.insertAll(
            _db.caffeineLogs,
            [
              for (final item in record.caffeineLogs)
                CaffeineLogsCompanion.insert(
                  entryId: entryId,
                  drinkType: item.drinkType.key,
                  caffeineMg: item.caffeineMg,
                  timeOfDay: item.timeOfDay,
                  note: Value(
                    item.note?.trim().isEmpty ?? true
                        ? null
                        : item.note!.trim(),
                  ),
                ),
            ],
          );
        });
      }

      return entryId;
    });
  }

  /// Toggles a single medication dose slot (`medicationId` + `scheduledTime`)
  /// on [dateKey] without disturbing any other fields of that day's record.
  /// Returns `true` if the dose is now marked taken, `false` if unmarked.
  Future<bool> toggleMedicationDose(
    String dateKey,
    MedicationItem medication,
    String scheduledTime,
  ) async {
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    final targetSlot = '${medication.id}@$scheduledTime';
    final currentLogs =
        List<MedicationLogItem>.from(existing?.medicationLogs ?? const []);
    final idx = currentLogs.indexWhere((l) => l.slotKey == targetSlot);

    final bool markedTaken;
    if (idx >= 0) {
      currentLogs.removeAt(idx);
      markedTaken = false;
    } else {
      currentLogs.add(
        MedicationLogItem(
          medicationId: medication.id,
          medicationName: medication.name,
          dosage: medication.dosage,
          scheduledTime: scheduledTime,
          takenAt: now,
        ),
      );
      markedTaken = true;
    }

    if (existing != null) {
      await saveRecord(
        existing.copyWith(medicationLogs: currentLogs, updatedAt: now),
      );
    } else if (markedTaken) {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          medicationLogs: currentLogs,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    return markedTaken;
  }

  /// Quickly increments today's (or a specific day's) hydration in milliliters.
  /// Creates the entry if none exists yet for [dateKey].
  Future<void> addHydration(String dateKey, int deltaMl) async {
    if (deltaMl == 0) return;
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    final currentMl = existing?.hydrationMl ?? 0;
    final nextMl =
        (currentMl + deltaMl).clamp(0, DaylogValidators.maxHydrationMl);

    if (existing != null) {
      await saveRecord(
        nextMl <= 0
            ? existing.copyWith(clearHydration: true, updatedAt: now)
            : existing.copyWith(hydrationMl: nextMl, updatedAt: now),
      );
    } else if (nextMl > 0) {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          hydrationMl: nextMl,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Quickly appends a food/snack log to [dateKey], creating the entry if needed.
  Future<void> addFoodLog(String dateKey, FoodLogItem item) async {
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    if (existing != null) {
      await saveRecord(
        existing.copyWith(
          foodLogs: [...existing.foodLogs, item],
          updatedAt: now,
        ),
      );
    } else {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          foodLogs: [item],
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Replaces all food & snack logs for [dateKey] immediately without altering
  /// other fields on the day's entry.
  Future<void> replaceFoodLogs(
    String dateKey,
    List<FoodLogItem> foodLogs,
  ) async {
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    if (existing != null) {
      await saveRecord(
        existing.copyWith(
          foodLogs: List.unmodifiable(foodLogs),
          updatedAt: now,
        ),
      );
    } else if (foodLogs.isNotEmpty) {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          foodLogs: List.unmodifiable(foodLogs),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Replaces all physical activity logs for [dateKey] immediately without
  /// altering other fields on the day's entry.
  Future<void> replaceActivities(
    String dateKey,
    List<ActivityItem> activities,
  ) async {
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    if (existing != null) {
      await saveRecord(
        existing.copyWith(
          activities: List.unmodifiable(activities),
          updatedAt: now,
        ),
      );
    } else if (activities.isNotEmpty) {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          activities: List.unmodifiable(activities),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Replaces all caffeine logs for [dateKey] immediately without altering
  /// other fields on the day's entry.
  Future<void> replaceCaffeineLogs(
    String dateKey,
    List<CaffeineLogItem> caffeineLogs,
  ) async {
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    if (existing != null) {
      await saveRecord(
        existing.copyWith(
          caffeineLogs: List.unmodifiable(caffeineLogs),
          updatedAt: now,
        ),
      );
    } else if (caffeineLogs.isNotEmpty) {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          caffeineLogs: List.unmodifiable(caffeineLogs),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Quickly appends a single caffeinated beverage to [dateKey].
  Future<void> addCaffeineLog(String dateKey, CaffeineLogItem item) async {
    final existing = await getRecordByDateKey(dateKey);
    final next = [
      ...(existing?.caffeineLogs ?? const <CaffeineLogItem>[]),
      item,
    ]..sort((a, b) => a.timeMinutes.compareTo(b.timeMinutes));
    await replaceCaffeineLogs(dateKey, next);
  }

  /// Replaces the day tags for [dateKey] immediately without altering other fields.
  Future<void> setDayTags(String dateKey, List<String> tags) async {
    final normalized = DayTagCodec.normalizeList(tags);
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    if (existing != null) {
      await saveRecord(
        existing.copyWith(
          dayTags: normalized,
          updatedAt: now,
        ),
      );
    } else if (normalized.isNotEmpty) {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          dayTags: normalized,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Quickly appends a physical activity to [dateKey], creating the entry if needed.
  Future<void> addActivity(String dateKey, ActivityItem item) async {
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    if (existing != null) {
      await saveRecord(
        existing.copyWith(
          activities: [...existing.activities, item],
          updatedAt: now,
        ),
      );
    } else {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          activities: [item],
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Quickly sets or updates the mood for [dateKey], creating the entry if needed.
  Future<void> setMood(String dateKey, MoodLevel mood) async {
    final existing = await getRecordByDateKey(dateKey);
    final now = DateTime.now();
    if (existing != null) {
      await saveRecord(
        existing.copyWith(
          mood: mood,
          updatedAt: now,
        ),
      );
    } else {
      await saveRecord(
        DailyRecord(
          dateKey: dateKey,
          mood: mood,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// Deletes an entry (and cascaded activities / habit logs) by canonical date key.
  Future<void> deleteRecordByDateKey(String dateKey) async {
    await (_db.delete(_db.dailyEntries)
          ..where((t) => t.dateKey.equals(dateKey)))
        .go();
  }

  // --- Habits CRUD ---

  Stream<List<HabitDefinition>> watchHabits({bool includeArchived = false}) {
    final query = _db.select(_db.habits)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch().map(
          (rows) => [
            for (final row in rows)
              HabitDefinition(
                id: row.id,
                name: row.name,
                iconKey: row.iconKey,
                sortOrder: row.sortOrder,
                isArchived: row.isArchived,
                createdAt: row.createdAt,
              ),
          ],
        );
  }

  Future<List<HabitDefinition>> getAllHabits(
      {bool includeArchived = true}) async {
    final query = _db.select(_db.habits)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    final rows = await query.get();
    return [
      for (final row in rows)
        HabitDefinition(
          id: row.id,
          name: row.name,
          iconKey: row.iconKey,
          sortOrder: row.sortOrder,
          isArchived: row.isArchived,
          createdAt: row.createdAt,
        ),
    ];
  }

  Future<int> createHabit({
    required String name,
    String iconKey = 'check',
  }) async {
    final error = DaylogValidators.validateHabitName(name);
    if (error != null) throw JournalValidationException(error);

    final existing = await _db.select(_db.habits).get();
    final nextOrder = existing.isEmpty
        ? 0
        : existing.map((h) => h.sortOrder).reduce((a, b) => a > b ? a : b) + 1;

    return _db.into(_db.habits).insert(
          HabitsCompanion.insert(
            name: name.trim(),
            iconKey: Value(iconKey),
            sortOrder: Value(nextOrder),
          ),
        );
  }

  Future<void> updateHabit({
    required int id,
    required String name,
    required String iconKey,
  }) async {
    final error = DaylogValidators.validateHabitName(name);
    if (error != null) throw JournalValidationException(error);

    await (_db.update(_db.habits)..where((t) => t.id.equals(id))).write(
      HabitsCompanion(
        name: Value(name.trim()),
        iconKey: Value(iconKey),
      ),
    );
  }

  Future<void> setHabitArchived(int id, bool archived) async {
    await (_db.update(_db.habits)..where((t) => t.id.equals(id))).write(
      HabitsCompanion(isArchived: Value(archived)),
    );
  }

  Future<void> deleteHabit(int id) async {
    await (_db.delete(_db.habits)..where((t) => t.id.equals(id))).go();
  }

  // --- Food & Snack Catalog CRUD ---

  Stream<List<FoodCatalogItem>> watchFoodItems({bool includeArchived = false}) {
    final query = _db.select(_db.foodItems)
      ..orderBy([
        (t) => OrderingTerm.desc(t.isCustom),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch().map(
          (rows) => [
            for (final row in rows)
              FoodCatalogItem(
                id: row.id,
                name: row.name,
                category: FoodCategory.fromKey(row.category),
                servingLabel: row.servingLabel,
                caloriesPerServing: row.caloriesPerServing,
                isCustom: row.isCustom,
                isArchived: row.isArchived,
                createdAt: row.createdAt,
              ),
          ],
        );
  }

  Future<List<FoodCatalogItem>> getAllFoodItems({
    bool includeArchived = true,
  }) async {
    final query = _db.select(_db.foodItems)
      ..orderBy([
        (t) => OrderingTerm.desc(t.isCustom),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    final rows = await query.get();
    return [
      for (final row in rows)
        FoodCatalogItem(
          id: row.id,
          name: row.name,
          category: FoodCategory.fromKey(row.category),
          servingLabel: row.servingLabel,
          caloriesPerServing: row.caloriesPerServing,
          isCustom: row.isCustom,
          isArchived: row.isArchived,
          createdAt: row.createdAt,
        ),
    ];
  }

  Future<FoodCatalogItem> createFoodItem({
    required String name,
    required FoodCategory category,
    required String servingLabel,
    required int caloriesPerServing,
    bool isCustom = true,
  }) async {
    final nameErr = DaylogValidators.validateFoodName(name);
    if (nameErr != null) throw JournalValidationException(nameErr);
    final servingErr = DaylogValidators.validateServingLabel(servingLabel);
    if (servingErr != null) throw JournalValidationException(servingErr);
    if (!DaylogValidators.isValidCaloriesPerServing(caloriesPerServing)) {
      throw const JournalValidationException(
        'Approximate calories per serving must be between 0 and 5,000 kcal.',
      );
    }

    final id = await _db.into(_db.foodItems).insert(
          FoodItemsCompanion.insert(
            name: name.trim(),
            category: Value(category.key),
            servingLabel: Value(servingLabel.trim()),
            caloriesPerServing: caloriesPerServing,
            isCustom: Value(isCustom),
          ),
        );

    final row = await (_db.select(_db.foodItems)..where((t) => t.id.equals(id)))
        .getSingle();
    return FoodCatalogItem(
      id: row.id,
      name: row.name,
      category: FoodCategory.fromKey(row.category),
      servingLabel: row.servingLabel,
      caloriesPerServing: row.caloriesPerServing,
      isCustom: row.isCustom,
      isArchived: row.isArchived,
      createdAt: row.createdAt,
    );
  }

  Future<void> updateFoodItem({
    required int id,
    required String name,
    required FoodCategory category,
    required String servingLabel,
    required int caloriesPerServing,
  }) async {
    final nameErr = DaylogValidators.validateFoodName(name);
    if (nameErr != null) throw JournalValidationException(nameErr);
    final servingErr = DaylogValidators.validateServingLabel(servingLabel);
    if (servingErr != null) throw JournalValidationException(servingErr);
    if (!DaylogValidators.isValidCaloriesPerServing(caloriesPerServing)) {
      throw const JournalValidationException(
        'Approximate calories per serving must be between 0 and 5,000 kcal.',
      );
    }

    await (_db.update(_db.foodItems)..where((t) => t.id.equals(id))).write(
      FoodItemsCompanion(
        name: Value(name.trim()),
        category: Value(category.key),
        servingLabel: Value(servingLabel.trim()),
        caloriesPerServing: Value(caloriesPerServing),
      ),
    );
  }

  Future<void> setFoodItemArchived(int id, bool archived) async {
    await (_db.update(_db.foodItems)..where((t) => t.id.equals(id))).write(
      FoodItemsCompanion(isArchived: Value(archived)),
    );
  }

  Future<void> deleteFoodItem(int id) async {
    await (_db.delete(_db.foodItems)..where((t) => t.id.equals(id))).go();
  }

  // ── Books & Daily Reading Progress ────────────────────────────────────────

  Stream<List<BookItem>> watchBooks({bool includeArchived = false}) {
    final query = _db.select(_db.books)
      ..orderBy([
        (t) => OrderingTerm.asc(t.isArchived),
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch().map(
          (rows) => [
            for (final row in rows)
              BookItem(
                id: row.id,
                title: row.title,
                totalPages: row.totalPages,
                isArchived: row.isArchived,
                createdAt: row.createdAt,
              ),
          ],
        );
  }

  Future<List<BookItem>> getAllBooks({bool includeArchived = true}) async {
    final query = _db.select(_db.books)
      ..orderBy([
        (t) => OrderingTerm.asc(t.isArchived),
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    final rows = await query.get();
    return [
      for (final row in rows)
        BookItem(
          id: row.id,
          title: row.title,
          totalPages: row.totalPages,
          isArchived: row.isArchived,
          createdAt: row.createdAt,
        ),
    ];
  }

  Future<int> createBook({
    required String title,
    required int totalPages,
  }) async {
    final titleErr = DaylogValidators.validateBookTitle(title);
    if (titleErr != null) throw JournalValidationException(titleErr);
    if (!DaylogValidators.isValidBookTotalPages(totalPages)) {
      throw const JournalValidationException(
        'Total pages must be between 1 and 50,000.',
      );
    }
    return _db.into(_db.books).insert(
          BooksCompanion.insert(
            title: title.trim(),
            totalPages: totalPages,
          ),
        );
  }

  Future<void> updateBook({
    required int id,
    required String title,
    required int totalPages,
  }) async {
    final titleErr = DaylogValidators.validateBookTitle(title);
    if (titleErr != null) throw JournalValidationException(titleErr);
    if (!DaylogValidators.isValidBookTotalPages(totalPages)) {
      throw const JournalValidationException(
        'Total pages must be between 1 and 50,000.',
      );
    }
    await (_db.update(_db.books)..where((t) => t.id.equals(id))).write(
      BooksCompanion(
        title: Value(title.trim()),
        totalPages: Value(totalPages),
      ),
    );
  }

  Future<void> setBookArchived(int id, {required bool archived}) async {
    await (_db.update(_db.books)..where((t) => t.id.equals(id))).write(
      BooksCompanion(isArchived: Value(archived)),
    );
  }

  Future<void> deleteBook(int id) async {
    await (_db.delete(_db.books)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Medications & Supplements CRUD
  // ---------------------------------------------------------------------------

  MedicationItem _mapMedicationRow(db.MedicationItem row) {
    return MedicationItem(
      id: row.id,
      name: row.name,
      dosage: row.dosage,
      scheduleTimes: MedicationItem.parseTimesCsv(row.scheduleTimesCsv),
      daysOfWeek: MedicationItem.parseDaysCsv(row.daysOfWeekCsv),
      reminderEnabled: row.reminderEnabled,
      reminderMinutesBefore: row.reminderMinutesBefore.clamp(0, 180),
      isTemporary: row.isTemporary,
      startDateKey: row.startDateKey,
      endDateKey: row.endDateKey,
      notes: row.notes,
      isArchived: row.isArchived,
      createdAt: row.createdAt,
    );
  }

  Stream<List<MedicationItem>> watchMedications(
      {bool includeArchived = false}) {
    final query = _db.select(_db.medicationItems)
      ..orderBy([
        (t) => OrderingTerm.asc(t.isArchived),
        (t) => OrderingTerm.desc(t.isTemporary),
        (t) => OrderingTerm.asc(t.name),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch().map(
          (rows) => [for (final row in rows) _mapMedicationRow(row)],
        );
  }

  Future<List<MedicationItem>> getAllMedications({
    bool includeArchived = true,
  }) async {
    final query = _db.select(_db.medicationItems)
      ..orderBy([
        (t) => OrderingTerm.asc(t.isArchived),
        (t) => OrderingTerm.desc(t.isTemporary),
        (t) => OrderingTerm.asc(t.name),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    final rows = await query.get();
    return [for (final row in rows) _mapMedicationRow(row)];
  }

  Future<int> createMedication({
    required String name,
    String? dosage,
    required List<String> scheduleTimes,
    required Set<int> daysOfWeek,
    bool reminderEnabled = true,
    int reminderMinutesBefore = 20,
    bool isTemporary = false,
    String? startDateKey,
    String? endDateKey,
    String? notes,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 80) {
      throw const JournalValidationException(
        'Medication name must be 1–80 characters.',
      );
    }
    final timesCsv = MedicationItem.timesToCsv(
      scheduleTimes.isEmpty ? const ['08:00'] : scheduleTimes,
    );
    final daysCsv = MedicationItem.daysToCsv(daysOfWeek);
    final trimmedDosage = dosage?.trim();
    final trimmedNotes = notes?.trim();

    return _db.into(_db.medicationItems).insert(
          MedicationItemsCompanion.insert(
            name: trimmedName,
            dosage: Value(
              (trimmedDosage == null || trimmedDosage.isEmpty)
                  ? null
                  : trimmedDosage,
            ),
            scheduleTimesCsv: Value(timesCsv),
            daysOfWeekCsv: Value(daysCsv),
            reminderEnabled: Value(reminderEnabled),
            reminderMinutesBefore: Value(reminderMinutesBefore.clamp(0, 180)),
            isTemporary: Value(isTemporary),
            startDateKey: Value(isTemporary ? startDateKey : null),
            endDateKey: Value(isTemporary ? endDateKey : null),
            notes: Value(
              (trimmedNotes == null || trimmedNotes.isEmpty)
                  ? null
                  : trimmedNotes,
            ),
          ),
        );
  }

  Future<void> updateMedication({
    required int id,
    required String name,
    String? dosage,
    required List<String> scheduleTimes,
    required Set<int> daysOfWeek,
    required bool reminderEnabled,
    required int reminderMinutesBefore,
    required bool isTemporary,
    String? startDateKey,
    String? endDateKey,
    String? notes,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 80) {
      throw const JournalValidationException(
        'Medication name must be 1–80 characters.',
      );
    }
    final timesCsv = MedicationItem.timesToCsv(
      scheduleTimes.isEmpty ? const ['08:00'] : scheduleTimes,
    );
    final daysCsv = MedicationItem.daysToCsv(daysOfWeek);
    final trimmedDosage = dosage?.trim();
    final trimmedNotes = notes?.trim();

    await (_db.update(_db.medicationItems)..where((t) => t.id.equals(id)))
        .write(
      MedicationItemsCompanion(
        name: Value(trimmedName),
        dosage: Value(
          (trimmedDosage == null || trimmedDosage.isEmpty)
              ? null
              : trimmedDosage,
        ),
        scheduleTimesCsv: Value(timesCsv),
        daysOfWeekCsv: Value(daysCsv),
        reminderEnabled: Value(reminderEnabled),
        reminderMinutesBefore: Value(reminderMinutesBefore.clamp(0, 180)),
        isTemporary: Value(isTemporary),
        startDateKey: Value(isTemporary ? startDateKey : null),
        endDateKey: Value(isTemporary ? endDateKey : null),
        notes: Value(
          (trimmedNotes == null || trimmedNotes.isEmpty) ? null : trimmedNotes,
        ),
      ),
    );
  }

  Future<void> setMedicationArchived(int id, bool archived) async {
    await (_db.update(_db.medicationItems)..where((t) => t.id.equals(id)))
        .write(MedicationItemsCompanion(isArchived: Value(archived)));
  }

  Future<void> deleteMedication(int id) async {
    await (_db.delete(_db.medicationItems)..where((t) => t.id.equals(id))).go();
  }

  void _validateRecord(DailyRecord record) {
    if (DaylogDateUtils.tryParseDateKey(record.dateKey) == null) {
      throw const JournalValidationException('Invalid entry date.');
    }
    if (!DaylogValidators.isValidWeightKg(record.weightKg)) {
      throw const JournalValidationException(
        'Weight must be between 10 kg and 500 kg.',
      );
    }
    if (!DaylogValidators.isValidHeightCm(record.heightCm)) {
      throw const JournalValidationException(
        'Height must be between 50 cm and 280 cm.',
      );
    }
    if (!DaylogValidators.isValidSleepMinutes(record.sleepMinutes)) {
      throw const JournalValidationException(
        'Sleep duration must be between 1 minute and 24 hours.',
      );
    }
    if (!DaylogValidators.isValidScore(record.sleepQuality?.score)) {
      throw const JournalValidationException('Invalid sleep quality rating.');
    }
    if (!DaylogValidators.isValidScore(record.mood?.score)) {
      throw const JournalValidationException('Invalid mood rating.');
    }
    if (!DaylogValidators.isValidHydrationMl(record.hydrationMl)) {
      throw const JournalValidationException(
        'Hydration must be between 0 ml and 15,000 ml.',
      );
    }
    if (!DaylogValidators.isValidSteps(record.steps)) {
      throw const JournalValidationException(
        'Steps must be between 0 and 250,000.',
      );
    }
    if (!DaylogValidators.isValidScreenTimeMinutes(record.screenTimeMinutes)) {
      throw const JournalValidationException(
        'Screen time must be between 0 and 1,440 minutes.',
      );
    }
    if (!DaylogValidators.isValidPulseBpm(record.pulseBpm)) {
      throw const JournalValidationException(
        'Pulse must be between 35 and 220 BPM.',
      );
    }
    final notesError = DaylogValidators.validateNotes(record.notes);
    if (notesError != null) {
      throw JournalValidationException(notesError);
    }
    for (final act in record.activities) {
      if (act.durationMinutes < DaylogValidators.minActivityMinutes ||
          act.durationMinutes > DaylogValidators.maxActivityMinutes) {
        throw const JournalValidationException(
          'Activity duration must be between 1 minute and 24 hours.',
        );
      }
      if (!DaylogValidators.isValidActivityCalories(act.estimatedCalories)) {
        throw const JournalValidationException(
          'Activity calorie estimate must be between 0 and 10,000 kcal.',
        );
      }
    }
    for (final c in record.caffeineLogs) {
      if (!DaylogValidators.isValidCaffeineMg(c.caffeineMg)) {
        throw const JournalValidationException(
          'Caffeine amount must be between 1 and 1,500 mg.',
        );
      }
      if (!DaylogValidators.isValidTimeOfDay(c.timeOfDay)) {
        throw const JournalValidationException(
          'Caffeine time must use HH:mm format.',
        );
      }
    }
    for (final food in record.foodLogs) {
      final nameErr = DaylogValidators.validateFoodName(food.foodName);
      if (nameErr != null) throw JournalValidationException(nameErr);
      final servingErr =
          DaylogValidators.validateServingLabel(food.servingLabel);
      if (servingErr != null) throw JournalValidationException(servingErr);
      if (!DaylogValidators.isValidServings(food.servings)) {
        throw const JournalValidationException(
          'Food servings must be between 0.1 and 50.',
        );
      }
      if (!DaylogValidators.isValidCaloriesPerServing(
        food.caloriesPerServing,
      )) {
        throw const JournalValidationException(
          'Food calories per serving must be between 0 and 5,000 kcal.',
        );
      }
      if (food.totalCalories < 0 || food.totalCalories > 50000) {
        throw const JournalValidationException(
          'Food calorie total is out of range.',
        );
      }
    }
    for (final reading in record.readingLogs) {
      if (reading.pageNumber < 0 ||
          reading.pageNumber > DaylogValidators.maxBookPages) {
        throw const JournalValidationException(
          'Reading page number is out of range.',
        );
      }
    }
  }

  /// Automatically syncs hardware-counted daily steps (`YYYY-MM-DD -> steps`)
  /// into SQLite [DailyEntries], preserving any higher existing step count and
  /// never inventing entries for zero-step days.
  Future<int> syncDailySteps(Map<String, int> dailyStepsByDateKey) async {
    if (dailyStepsByDateKey.isEmpty) return 0;
    final now = DateTime.now();
    var updatedCount = 0;

    await _db.transaction(() async {
      for (final entry in dailyStepsByDateKey.entries) {
        final dateKey = entry.key;
        final steps = entry.value;
        if (DaylogDateUtils.tryParseDateKey(dateKey) == null) continue;
        if (steps <= 0 || !DaylogValidators.isValidSteps(steps)) continue;

        final existing = await (_db.select(_db.dailyEntries)
              ..where((t) => t.dateKey.equals(dateKey)))
            .getSingleOrNull();

        if (existing == null) {
          await _db.into(_db.dailyEntries).insert(
                DailyEntriesCompanion.insert(
                  dateKey: dateKey,
                  steps: Value(steps),
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
          updatedCount++;
        } else {
          final current = existing.steps ?? 0;
          if (steps > current) {
            await (_db.update(_db.dailyEntries)
                  ..where((t) => t.id.equals(existing.id)))
                .write(
              DailyEntriesCompanion(
                steps: Value(steps),
                updatedAt: Value(now),
              ),
            );
            updatedCount++;
          }
        }
      }
    });

    return updatedCount;
  }

  /// Sets or clears steps for a specific `YYYY-MM-DD` day cleanly.
  Future<void> setStepsForDate(String dateKey, int? steps) async {
    if (DaylogDateUtils.tryParseDateKey(dateKey) == null) {
      throw JournalValidationException('Invalid date key: $dateKey');
    }
    if (!DaylogValidators.isValidSteps(steps)) {
      throw const JournalValidationException(
        'Steps must be between 0 and 250,000.',
      );
    }
    final normalized = (steps != null && steps <= 0) ? null : steps;
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.dailyEntries)
            ..where((t) => t.dateKey.equals(dateKey)))
          .getSingleOrNull();
      if (existing == null) {
        if (normalized == null) return;
        await _db.into(_db.dailyEntries).insert(
              DailyEntriesCompanion.insert(
                dateKey: dateKey,
                steps: Value(normalized),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        await (_db.update(_db.dailyEntries)
              ..where((t) => t.id.equals(existing.id)))
            .write(
          DailyEntriesCompanion(
            steps: Value(normalized),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  /// Automatically syncs Android UsageStats daily screen time (`YYYY-MM-DD -> minutes`)
  /// into SQLite [DailyEntries], preserving any higher existing value and never
  /// inventing entries for zero-minute days.
  Future<int> syncDailyScreenTime(
      Map<String, int> dailyMinutesByDateKey) async {
    if (dailyMinutesByDateKey.isEmpty) return 0;
    final now = DateTime.now();
    var updatedCount = 0;

    await _db.transaction(() async {
      for (final entry in dailyMinutesByDateKey.entries) {
        final dateKey = entry.key;
        final minutes = entry.value;
        if (DaylogDateUtils.tryParseDateKey(dateKey) == null) continue;
        if (minutes <= 0 ||
            !DaylogValidators.isValidScreenTimeMinutes(minutes)) {
          continue;
        }

        final existing = await (_db.select(_db.dailyEntries)
              ..where((t) => t.dateKey.equals(dateKey)))
            .getSingleOrNull();

        if (existing == null) {
          await _db.into(_db.dailyEntries).insert(
                DailyEntriesCompanion.insert(
                  dateKey: dateKey,
                  screenTimeMinutes: Value(minutes),
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
          updatedCount++;
        } else {
          final current = existing.screenTimeMinutes ?? 0;
          if (minutes > current) {
            await (_db.update(_db.dailyEntries)
                  ..where((t) => t.id.equals(existing.id)))
                .write(
              DailyEntriesCompanion(
                screenTimeMinutes: Value(minutes),
                updatedAt: Value(now),
              ),
            );
            updatedCount++;
          }
        }
      }
    });

    return updatedCount;
  }

  /// Sets or clears an optional approximate resting pulse (BPM) for a
  /// specific `YYYY-MM-DD` day cleanly.
  Future<void> setPulseBpmForDate(String dateKey, int? bpm) async {
    if (DaylogDateUtils.tryParseDateKey(dateKey) == null) {
      throw JournalValidationException('Invalid date key: $dateKey');
    }
    if (!DaylogValidators.isValidPulseBpm(bpm)) {
      throw const JournalValidationException(
        'Pulse must be between 35 and 220 BPM.',
      );
    }
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.dailyEntries)
            ..where((t) => t.dateKey.equals(dateKey)))
          .getSingleOrNull();
      if (existing == null) {
        if (bpm == null) return;
        await _db.into(_db.dailyEntries).insert(
              DailyEntriesCompanion.insert(
                dateKey: dateKey,
                pulseBpm: Value(bpm),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        await (_db.update(_db.dailyEntries)
              ..where((t) => t.id.equals(existing.id)))
            .write(
          DailyEntriesCompanion(
            pulseBpm: Value(bpm),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }
}

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return JournalRepository(db);
});

/// Canonical `YYYY-MM-DD` date key representing "today". Updated on app resume
/// and screen checks so midnight rollovers never leave [todayRecordProvider]
/// stuck on a previous calendar day.
final currentDateKeyProvider = StateProvider<String>((ref) {
  return DaylogDateUtils.toDateKey(DaylogDateUtils.today());
});

final allRecordsProvider = StreamProvider<List<DailyRecord>>((ref) {
  return ref.watch(journalRepositoryProvider).watchAllRecords();
});

/// Reactive view of today's [DailyRecord] derived directly from
/// [allRecordsProvider] + [currentDateKeyProvider] so Home, More, Medications,
/// and Activity Ideas always share one synchronized source of truth.
final todayRecordProvider = Provider<AsyncValue<DailyRecord?>>((ref) {
  final todayKey = ref.watch(currentDateKeyProvider);
  final allAsync = ref.watch(allRecordsProvider);
  return allAsync.whenData((records) {
    for (final record in records) {
      if (record.dateKey == todayKey) return record;
    }
    return null;
  });
});

final activeHabitsProvider = StreamProvider<List<HabitDefinition>>((ref) {
  return ref
      .watch(journalRepositoryProvider)
      .watchHabits(includeArchived: false);
});

final allHabitsProvider = StreamProvider<List<HabitDefinition>>((ref) {
  return ref
      .watch(journalRepositoryProvider)
      .watchHabits(includeArchived: true);
});

final activeFoodItemsProvider = StreamProvider<List<FoodCatalogItem>>((ref) {
  return ref
      .watch(journalRepositoryProvider)
      .watchFoodItems(includeArchived: false);
});

final allFoodItemsProvider = StreamProvider<List<FoodCatalogItem>>((ref) {
  return ref
      .watch(journalRepositoryProvider)
      .watchFoodItems(includeArchived: true);
});

final activeBooksProvider = StreamProvider<List<BookItem>>((ref) {
  return ref
      .watch(journalRepositoryProvider)
      .watchBooks(includeArchived: false);
});

final allBooksProvider = StreamProvider<List<BookItem>>((ref) {
  return ref.watch(journalRepositoryProvider).watchBooks(includeArchived: true);
});

final activeMedicationsProvider = StreamProvider<List<MedicationItem>>((ref) {
  return ref
      .watch(journalRepositoryProvider)
      .watchMedications(includeArchived: false);
});

final allMedicationsProvider = StreamProvider<List<MedicationItem>>((ref) {
  return ref
      .watch(journalRepositoryProvider)
      .watchMedications(includeArchived: true);
});

/// Reactive map of each book's latest logged page number across all recorded days.
final latestBookPagesProvider = Provider<Map<int, int>>((ref) {
  final records = ref.watch(allRecordsProvider).valueOrNull;
  if (records == null) return const {};
  // `records` is ordered newest-first, so the first seen entry per bookId is latest.
  final latest = <int, int>{};
  for (final record in records) {
    for (final log in record.readingLogs) {
      latest.putIfAbsent(log.bookId, () => log.pageNumber);
    }
  }
  return latest;
});

final latestHeightProvider =
    FutureProvider<({double heightCm, String dateKey})?>((ref) {
  // Re-evaluate whenever records change.
  ref.watch(allRecordsProvider);
  return ref.watch(journalRepositoryProvider).getLatestRecordedHeight();
});

/// Reactive latest logged body weight (kg) derived from [allRecordsProvider],
/// optionally used to scale rough MET activity burn estimates.
final latestWeightProvider = Provider<({double weightKg, String dateKey})?>((
  ref,
) {
  final records = ref.watch(allRecordsProvider).valueOrNull;
  if (records == null) return null;
  for (final record in records) {
    if (record.weightKg != null) {
      return (weightKg: record.weightKg!, dateKey: record.dateKey);
    }
  }
  return null;
});

/// Finds the most recent recorded weight and height prior to [currentDateKey]
/// (falling back to any other logged day if none exists earlier) so body
/// measurement sliders start cleanly at the user's previous logged values.
({
  ({double weightKg, String dateKey})? previousWeight,
  ({double heightCm, String dateKey})? previousHeight,
}) previousBodyMeasurementsForDate(
  List<DailyRecord> records,
  String currentDateKey,
) {
  ({double weightKg, String dateKey})? priorWeight;
  ({double weightKg, String dateKey})? fallbackWeight;
  ({double heightCm, String dateKey})? priorHeight;
  ({double heightCm, String dateKey})? fallbackHeight;

  // `records` is ordered newest-first; ensure chronological fallback safely.
  final sortedDesc = List<DailyRecord>.from(records)
    ..sort((a, b) => b.dateKey.compareTo(a.dateKey));

  for (final record in sortedDesc) {
    if (record.dateKey == currentDateKey) continue;
    final isEarlier = record.dateKey.compareTo(currentDateKey) < 0;

    if (record.weightKg != null) {
      if (isEarlier && priorWeight == null) {
        priorWeight = (weightKg: record.weightKg!, dateKey: record.dateKey);
      }
      fallbackWeight ??= (weightKg: record.weightKg!, dateKey: record.dateKey);
    }

    if (record.heightCm != null) {
      if (isEarlier && priorHeight == null) {
        priorHeight = (heightCm: record.heightCm!, dateKey: record.dateKey);
      }
      fallbackHeight ??= (heightCm: record.heightCm!, dateKey: record.dateKey);
    }

    if (priorWeight != null && priorHeight != null) break;
  }

  return (
    previousWeight: priorWeight ?? fallbackWeight,
    previousHeight: priorHeight ?? fallbackHeight,
  );
}

/// Reactive provider returning the previous logged weight & height relative to
/// a given canonical `YYYY-MM-DD` date key.
final previousBodyMeasurementsProvider = Provider.family<
    ({
      ({double weightKg, String dateKey})? previousWeight,
      ({double heightCm, String dateKey})? previousHeight,
    }),
    String>((ref, currentDateKey) {
  final records = ref.watch(allRecordsProvider).valueOrNull;
  if (records == null || records.isEmpty) {
    return (previousWeight: null, previousHeight: null);
  }
  return previousBodyMeasurementsForDate(records, currentDateKey);
});
