import 'package:flutter/material.dart';

import '../../core/utils/date_utils.dart';
import '../../core/utils/unit_converter.dart';
import 'activity_type.dart';
import 'book_item.dart';
import 'caffeine_and_tags.dart';
import 'food_item.dart';
import 'medication_item.dart';
import 'mood_level.dart';
import 'sleep_quality.dart';

/// A single physical activity session recorded within a daily journal entry.
@immutable
class ActivityItem {
  const ActivityItem({
    this.id,
    required this.type,
    required this.durationMinutes,
    this.intensity,
    this.estimatedCalories,
    this.note,
  });

  final int? id;
  final ActivityType type;
  final int durationMinutes;
  final ActivityIntensity? intensity;

  /// Optional user-specified or saved rough calorie burn estimate (kcal).
  /// When null, [effectiveCaloriesBurned] computes a rough estimate from type,
  /// duration, and intensity.
  final int? estimatedCalories;
  final String? note;

  /// Rough approximate calories burned for this session (never exact).
  int get effectiveCaloriesBurned =>
      estimatedCalories ??
      type.estimateCalories(durationMinutes, intensity: intensity);

  ActivityItem copyWith({
    int? id,
    ActivityType? type,
    int? durationMinutes,
    ActivityIntensity? intensity,
    bool clearIntensity = false,
    int? estimatedCalories,
    bool clearEstimatedCalories = false,
    String? note,
    bool clearNote = false,
  }) {
    return ActivityItem(
      id: id ?? this.id,
      type: type ?? this.type,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      intensity: clearIntensity ? null : (intensity ?? this.intensity),
      estimatedCalories: clearEstimatedCalories
          ? null
          : (estimatedCalories ?? this.estimatedCalories),
      note: clearNote ? null : (note ?? this.note),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ActivityItem &&
            id == other.id &&
            type == other.type &&
            durationMinutes == other.durationMinutes &&
            intensity == other.intensity &&
            estimatedCalories == other.estimatedCalories &&
            note == other.note;
  }

  @override
  int get hashCode => Object.hash(
        id,
        type,
        durationMinutes,
        intensity,
        estimatedCalories,
        note,
      );
}

/// User-defined or starter daily habit definition.
@immutable
class HabitDefinition {
  const HabitDefinition({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.sortOrder,
    required this.isArchived,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String iconKey;
  final int sortOrder;
  final bool isArchived;
  final DateTime createdAt;

  IconData get icon => habitIconForKey(iconKey);

  static const Map<String, IconData> availableIcons = {
    'stretch': Icons.accessibility_new_rounded,
    'walk': Icons.park_rounded,
    'book': Icons.menu_book_rounded,
    'mindful': Icons.spa_rounded,
    'moon': Icons.bedtime_rounded,
    'water': Icons.water_drop_rounded,
    'sun': Icons.wb_sunny_rounded,
    'journal': Icons.edit_note_rounded,
    'leaf': Icons.eco_rounded,
    'music': Icons.headphones_rounded,
    'check': Icons.check_circle_outline_rounded,
  };

  static IconData habitIconForKey(String key) =>
      availableIcons[key] ?? Icons.check_circle_outline_rounded;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is HabitDefinition &&
            id == other.id &&
            name == other.name &&
            iconKey == other.iconKey &&
            sortOrder == other.sortOrder &&
            isArchived == other.isArchived;
  }

  @override
  int get hashCode => Object.hash(id, name, iconKey, sortOrder, isArchived);
}

/// Complete domain representation of a single day's journal entry,
/// including attached physical activities, food/snack logs, and completed habit IDs.
@immutable
class DailyRecord {
  const DailyRecord({
    this.id,
    required this.dateKey,
    this.weightKg,
    this.heightCm,
    this.sleepMinutes,
    this.sleepQuality,
    this.hydrationMl,
    this.steps,
    this.screenTimeMinutes,
    this.pulseBpm,
    this.mood,
    this.notes,
    this.activities = const [],
    this.foodLogs = const [],
    this.completedHabitIds = const {},
    this.readingLogs = const [],
    this.medicationLogs = const [],
    this.caffeineLogs = const [],
    this.dayTags = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String dateKey;
  final double? weightKg;
  final double? heightCm;
  final int? sleepMinutes;
  final SleepQuality? sleepQuality;
  final int? hydrationMl;
  final int? steps;
  final int? screenTimeMinutes;
  final int? pulseBpm;
  final MoodLevel? mood;
  final String? notes;
  final List<ActivityItem> activities;
  final List<FoodLogItem> foodLogs;
  final Set<int> completedHabitIds;
  final List<BookReadingLogItem> readingLogs;
  final List<MedicationLogItem> medicationLogs;
  final List<CaffeineLogItem> caffeineLogs;
  final List<String> dayTags;
  final DateTime createdAt;
  final DateTime updatedAt;

  DateTime get date => DaylogDateUtils.parseDateKey(dateKey);

  int get totalActivityMinutes =>
      activities.fold(0, (sum, item) => sum + item.durationMinutes);

  /// Approximate total calories consumed from logged food & snacks (never exact).
  int get totalFoodCalories =>
      foodLogs.fold(0, (sum, item) => sum + item.totalCalories);

  /// Approximate total calories burned from logged activities (never exact).
  int get totalActivityCalories =>
      activities.fold(0, (sum, item) => sum + item.effectiveCaloriesBurned);

  /// Approximate total caffeine intake in mg logged for this day.
  int get totalCaffeineMg =>
      caffeineLogs.fold(0, (sum, item) => sum + item.caffeineMg);

  /// Chronologically latest caffeinated beverage logged today, or null.
  CaffeineLogItem? get latestCaffeineLog {
    if (caffeineLogs.isEmpty) return null;
    CaffeineLogItem latest = caffeineLogs.first;
    for (final item in caffeineLogs.skip(1)) {
      if (item.timeMinutes >= latest.timeMinutes) {
        latest = item;
      }
    }
    return latest;
  }

  /// Whether any caffeinated beverage was logged at or after 14:00.
  bool get hasLateCaffeine =>
      caffeineLogs.any((item) => item.isAfternoonOrEvening);

  /// Whether any food intake or physical activity is recorded for this day.
  bool get hasEnergyData => foodLogs.isNotEmpty || activities.isNotEmpty;

  /// Neutral approximate difference (`intake - activity burn`), or null when
  /// neither food nor activity was logged.
  int? get netEstimatedCalories =>
      hasEnergyData ? totalFoodCalories - totalActivityCalories : null;

  /// Pure mathematical BMI when both weight and height are recorded for this
  /// day, or `null` otherwise (strictly informational, never medical advice).
  double? get bmi => UnitConverter.calculateBmi(
        weightKg: weightKg,
        heightCm: heightCm,
      );

  bool get hasAnyContent =>
      weightKg != null ||
      heightCm != null ||
      sleepMinutes != null ||
      sleepQuality != null ||
      hydrationMl != null ||
      (steps != null && steps! > 0) ||
      (screenTimeMinutes != null && screenTimeMinutes! > 0) ||
      pulseBpm != null ||
      mood != null ||
      (notes != null && notes!.trim().isNotEmpty) ||
      activities.isNotEmpty ||
      foodLogs.isNotEmpty ||
      completedHabitIds.isNotEmpty ||
      readingLogs.isNotEmpty ||
      medicationLogs.isNotEmpty ||
      caffeineLogs.isNotEmpty ||
      dayTags.isNotEmpty;

  /// Count of populated core dimensions for quick overview badges.
  int get recordedFieldCount {
    var count = 0;
    if (mood != null) count++;
    if (sleepMinutes != null || sleepQuality != null) count++;
    if (hydrationMl != null && hydrationMl! > 0) count++;
    if (steps != null && steps! > 0) count++;
    if (screenTimeMinutes != null && screenTimeMinutes! > 0) count++;
    if (pulseBpm != null) count++;
    if (foodLogs.isNotEmpty) count++;
    if (activities.isNotEmpty) count++;
    if (completedHabitIds.isNotEmpty) count++;
    if (readingLogs.isNotEmpty) count++;
    if (medicationLogs.isNotEmpty) count++;
    if (caffeineLogs.isNotEmpty) count++;
    if (dayTags.isNotEmpty) count++;
    if (weightKg != null || heightCm != null) count++;
    if (notes != null && notes!.trim().isNotEmpty) count++;
    return count;
  }

  DailyRecord copyWith({
    int? id,
    String? dateKey,
    double? weightKg,
    bool clearWeight = false,
    double? heightCm,
    bool clearHeight = false,
    int? sleepMinutes,
    bool clearSleepMinutes = false,
    SleepQuality? sleepQuality,
    bool clearSleepQuality = false,
    int? hydrationMl,
    bool clearHydration = false,
    int? steps,
    bool clearSteps = false,
    int? screenTimeMinutes,
    bool clearScreenTime = false,
    int? pulseBpm,
    bool clearPulseBpm = false,
    MoodLevel? mood,
    bool clearMood = false,
    String? notes,
    bool clearNotes = false,
    List<ActivityItem>? activities,
    List<FoodLogItem>? foodLogs,
    Set<int>? completedHabitIds,
    List<BookReadingLogItem>? readingLogs,
    List<MedicationLogItem>? medicationLogs,
    List<CaffeineLogItem>? caffeineLogs,
    List<String>? dayTags,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyRecord(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      heightCm: clearHeight ? null : (heightCm ?? this.heightCm),
      sleepMinutes:
          clearSleepMinutes ? null : (sleepMinutes ?? this.sleepMinutes),
      sleepQuality:
          clearSleepQuality ? null : (sleepQuality ?? this.sleepQuality),
      hydrationMl: clearHydration ? null : (hydrationMl ?? this.hydrationMl),
      steps: clearSteps ? null : (steps ?? this.steps),
      screenTimeMinutes: clearScreenTime
          ? null
          : (screenTimeMinutes ?? this.screenTimeMinutes),
      pulseBpm: clearPulseBpm ? null : (pulseBpm ?? this.pulseBpm),
      mood: clearMood ? null : (mood ?? this.mood),
      notes: clearNotes ? null : (notes ?? this.notes),
      activities: activities ?? this.activities,
      foodLogs: foodLogs ?? this.foodLogs,
      completedHabitIds: completedHabitIds ?? this.completedHabitIds,
      readingLogs: readingLogs ?? this.readingLogs,
      medicationLogs: medicationLogs ?? this.medicationLogs,
      caffeineLogs: caffeineLogs ?? this.caffeineLogs,
      dayTags: dayTags ?? this.dayTags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
